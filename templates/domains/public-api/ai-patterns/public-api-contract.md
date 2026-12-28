---
name: public-api-contract
description: "Pattern: Public API contract (versioned, keyed, paginated, deprecation-safe)"
kind: ai-pattern
---

# Pattern: Public API contract (versioned, keyed, paginated, deprecation-safe)

For any endpoint called by code you do not release yourself. In GraphQL and gRPC the promise is the same; field deprecation and protobuf's numbering rules replace versions.

Order: key check → scope → rate limit → validation → idempotency → use-case → **mapper**. One place owns each step, so a new endpoint only declares its scope, schema and mapper. The mapper translates status through a table (`STATUS_V1[o.status]`), so a new internal status needs a decision there.

- **Paging**: `WHERE account_id = $1 AND (created_at, id) < ($2, $3) ORDER BY created_at DESC, id DESC`, one row more than the page to know if there is a next. The cursor keeps the time at the database's full precision: a JavaScript date cuts microseconds, and rows are skipped or repeated. A malformed cursor is a 400. Server maximum: `THR-PAGINATION`.
- **Errors**: one shape (`THR-ERR-ENVELOPE`) with stable codes and a request id.
- **Ids** are opaque: counting ids show volume.
- **Record key, version and route per call**, to know who still uses the old version.

## Idempotency

Insert `(account_id, key, body_hash, status = 'running')` under a unique key **before** the work. On conflict: another body is 422; `running` is 409 with `Retry-After`; `done` returns the stored status and body. Reading first and storing afterwards lets two retries both run. The key belongs to the account, not the API key, or rotation breaks a retry. Release it when nothing was done (a validation error), and let a stuck `running` row be settled.

## Keys

- 32 random bytes with a readable prefix that says whose key it is and live or test, so secret scanners find it.
- A plain SHA-256 is right for a random secret; a slow password hash on every request only adds load. Look up by the clear prefix, compare in constant time.
- Scopes, an expiry, the secret shown once.
- **Rotation**: the check must accept the old key until `revoke_at`, or the grace period does not exist. Revoking clears any cached check.

## Ending a version

```
Deprecation: @1767225600
Sunset: Wed, 01 Jul 2026 00:00:00 GMT
Link: <https://docs.example.com/v2-guide>; rel="deprecation"
```

`Deprecation` (RFC 9745) is a Unix time after `@`; the older `true` came from a draft. `Sunset` is RFC 8594. Before the date, write to the keys still calling. A short planned outage finds those who do not read mail.

**CI**: produce the spec from the running app, compare it with the committed one, and run a breaking-change tool (`oasdiff breaking old.yaml new.yaml`).

Prove: add a column to the table, the response does not change; the same create twice at once, one order; page through 1,000 rows made in the same second, each once; a replaced key works before `revoke_at`, not after.
