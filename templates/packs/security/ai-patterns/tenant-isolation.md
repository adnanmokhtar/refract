---
name: tenant-isolation
description: "Pattern: one tenant can never read, write or guess another's data"
kind: pattern
pack: security
---

# Pattern: Tenant isolation (security lens)

> **Hard rule** — Every data access is scoped to one tenant, taken from the signed-in context and never from the client. No tenant in the context → stop, never "all".

How to build it (request context, base repository) is the backend pack's `multi-tenancy` pattern. This page says what must hold and how it breaks.

## Layers, each checked on its own

1. **Identity:** tenant from the session, token or verified webhook. A public `X-Tenant-Id` header is an attack.
2. **Query:** the base repository adds the condition, so no query can forget it. Raw SQL adds it by hand.
3. **Below the app:** the database refuses the row, where it can (next section).
4. **Cache:** tenant in the key, by one helper.
5. **Files:** tenant in the path, signed links scoped.
6. **Events and jobs:** tenant in the envelope; the consumer enters it again.
7. **Search, analytics, exports:** the same condition on the second path. This is the usual blind spot.

## The below-app layer (engine-conditional)

Find out what the engine can do before you grade it.

| Engine | Mechanism | How it looks on and does nothing |
|---|---|---|
| Row policies (Postgres) | `ENABLE ROW LEVEL SECURITY`, `CREATE POLICY` | the app connects as the table's owner without `FORCE ROW LEVEL SECURITY`, or as a superuser or `BYPASSRLS` role ([docs](https://www.postgresql.org/docs/current/ddl-rowsecurity.html)); or the policy passes when the setting is empty |
| No row policies (MySQL) | a definer's view `WITH CHECK OPTION`, a user per tenant, or a schema per tenant | the app can still reach the base table; the pool does not switch user |
| Schema or database per tenant | the connection | a pooled connection used again without switching |

**Grade** (same as `@tenant-isolation-reviewer` § Grading the below-app layer):
- The engine offers one and it is unused → **HIGH**, naming it and the tables.
- The engine offers none → **MEDIUM**, an accepted limit: the filter is the only query path, and a two-tenant test runs in CI. Never report it as a fault nobody can fix.
- The project **declares** in writing which paths each layer guards, with a test that holds it → grade against that. A path declared under the layer that runs outside it is **HIGH**. A declared app-only path still meets the MEDIUM row's conditions, and a call the filter does not reach (raw SQL, an unfiltered builder, `upsert`, `insert`) is still a way around (§ Know which ORM calls the filter actually reaches).

## How it leaks

```ts
// 1. A query that left the scoped path. The write is worse than the read.
db.query('UPDATE invoices SET status = ? WHERE id = ?', [s, id]);                    // any tenant's row
db.query('UPDATE invoices SET status = ? WHERE id = ? AND tenant_id = ?', [s, id, t]); // 0 rows → 404

// 2. A key without the tenant.
cache.set(`invoice:${id}`, row);              // B reads A's row
cache.set(key(tenant, 'invoice', id), row);

// 3. A job that lost its tenant.
queue.push({ invoiceId });                    // later: empty context, every row
queue.push({ tenant, invoiceId });            // consumer: runWithTenant(job.tenant, …), throws when absent
```

Look for 1 in reports, exports, admin tools, counts, joins and subqueries. For 2 in in-process maps, in the call that clears a key, in counters and rendered pieces. For 3 in retries, dead letters, schedules, webhooks and streams.

## Review

- For each resource: A's user, B's id, on read, update **and** delete → 404.
- Search every way around the filter; each needs a written reason.
- List the tables with no tenant column, before reading queries.
- **One two-tenant test per repository:** seed A and B, ask as A, zero of B.

## Detectors

Each finding: `path:line`, what matched, the fix. `report-with-fix`: tenant from the client · query with no tenant · key with no tenant · id route with no check · context lost in a job. `report-flagged`: a way around with no reason (blocker until there is one) · second path unscoped · a second layer that does nothing, which is worse than none because people count on it. `dismiss`: data that is global on purpose, written down.
