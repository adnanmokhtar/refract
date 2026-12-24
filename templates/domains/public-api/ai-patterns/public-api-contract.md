---
name: public-api-contract
description: "Pattern: Public API contract (versioned, keyed, paginated, deprecation-safe)"
kind: ai-pattern
---

# Pattern: Public API contract (versioned, keyed, paginated, deprecation-safe)

**Use it** for any endpoint called by code you do not release yourself.

**Not** for calls between your own services, or a backend serving one client you ship together with it. In GraphQL and gRPC the promise is the same; field deprecation and protobuf's numbering rules replace versions.

## Shape

Key check → scope → rate limit → validation → idempotency → use-case → **mapper** → response. One place owns each step, so a new endpoint only declares its scope, schema and mapper.

## Example: one resource

```ts
@Controller({ path: 'orders', version: '1' })
@UseGuards(ApiKeyGuard, RateLimitGuard)
export class OrdersV1Controller {
  @Get() @RequireScope('orders:read')
  async list(@Query(new Zod(ListQuery)) q: ListQuery, @Caller() c: Caller) {
    const limit = Math.min(q.limit ?? DEFAULT_PAGE, MAX_PAGE);
    const after = q.cursor ? parseCursor(q.cursor) : null;       // malformed: 400, not 500
    const rows = await this.orders.page(c.accountId, after, limit + 1);
    // WHERE account_id = $1 AND (created_at, id) < ($2, $3) ORDER BY created_at DESC, id DESC
    const page = rows.slice(0, limit);
    return {
      data: page.map((o) => toOrderV1(o, c.scopes)),
      page: { nextCursor: rows.length > limit ? cursorOf(page.at(-1)!) : null },
    };
  }

  @Post() @RequireScope('orders:write') @UseInterceptors(Idempotent)
  async create(@Body(new Zod(CreateOrderV1)) body: CreateOrderV1, @Caller() c: Caller) {
    return toOrderV1(await this.orders.create(c.accountId, body), c.scopes);
  }
}

export function toOrderV1(o: Order, scopes: Set<Scope>): OrderV1 {
  return {
    id: o.publicId,
    status: STATUS_V1[o.status],             // a new internal status needs a decision here
    total: { amountMinor: o.totalMinor, currency: o.currency },
    createdAt: o.createdAt.toISOString(),
    ...(scopes.has('orders:pii') && { customerEmail: o.customerEmail }),
  };
}
```

The cursor keeps the time at the database's full precision. A JavaScript date cuts microseconds, and rows are then skipped or repeated.

## Idempotency

Insert `(account_id, key, body_hash, status = 'running')` under a unique key **before** the work. On conflict: another body is 422; `running` is 409 with `Retry-After`; `done` returns the stored status and body. Reading first and storing afterwards lets two retries both run. Release the key when nothing was done (a validation error), and let a stuck `running` row be settled.

## Keys

- 32 random bytes with a readable prefix that says whose key it is and live or test, so secret scanners find it.
- A plain SHA-256 is right for a random secret. Slow password hashes on every request only add load.
- Look up by the clear prefix, compare hashes in constant time, refuse expired and revoked.
- **Rotation**: the old key keeps working until `revoke_at`. The check must accept a key that is being replaced, or the grace period does not exist.
- Revoking clears any cached check.

## Ending a version

```
Deprecation: @1767225600
Sunset: Wed, 01 Jul 2026 00:00:00 GMT
Link: <https://docs.example.com/v2-guide>; rel="deprecation"
```

`Deprecation` (RFC 9745) is a Unix time after `@`; the older `true` came from a draft. `Sunset` is RFC 8594. Before the date, list the keys still calling and write to them. A short planned outage finds those who do not read mail.

## Contract check in CI

Produce the spec from the running app, compare it with the committed one, and run a breaking-change tool (`oasdiff breaking old.yaml new.yaml`).

## Prove it

- Add a column to the table: the response does not change.
- Another account's order id: 404 on read, update and delete.
- The same create twice at once with one key: one order.
- Page through 1,000 rows made in the same second: each once.
- A replaced key works before `revoke_at`, not after.
