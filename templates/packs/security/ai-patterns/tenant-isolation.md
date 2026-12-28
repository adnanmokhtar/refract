---
name: tenant-isolation
description: "Pattern: one tenant can never read, write or guess another's data"
kind: pattern
pack: security
---

# Pattern: Tenant isolation (security lens)

> **Hard rule** — Every data access is scoped to one tenant, taken from the signed-in context and never from the client. No tenant in the context → stop, never "all".

How to build it (request context, base repository) is the backend pack's `multi-tenancy` pattern. This page says what must hold.

## Layers, each checked on its own

1. **Identity:** tenant from the session, token or verified webhook. A public `X-Tenant-Id` header is an attack.
2. **Query:** the base repository adds the condition. Raw SQL adds it by hand, and the write is worse than the read: `… WHERE id = ? AND tenant_id = ?`, 0 rows → 404.
3. **Below the app:** the database refuses the row, where it can (next section).
4. **Cache:** tenant in the key, by one helper, in the call that clears it too.
5. **Files:** tenant in the path, signed links scoped.
6. **Events and jobs:** tenant in the envelope; the consumer enters it again and throws when it is absent. Retries, dead letters and schedules too.
7. **Search, analytics, exports, counts, admin tools:** the same condition on the second path. This is the usual blind spot.

## The below-app layer (engine-conditional)

Find out what the engine can do before you grade it.

| Engine | Mechanism | How it looks on and does nothing |
|---|---|---|
| Row policies (Postgres) | `ENABLE ROW LEVEL SECURITY`, `CREATE POLICY` | the app connects as the table's owner without `FORCE ROW LEVEL SECURITY`, or as a superuser or `BYPASSRLS` role ([docs](https://www.postgresql.org/docs/current/ddl-rowsecurity.html)); or the policy passes when the setting is empty |
| No row policies (MySQL) | a definer's view `WITH CHECK OPTION`, a user per tenant, or a schema per tenant | the app can still reach the base table; the pool does not switch user |
| Schema or database per tenant | the connection | a pooled connection used again without switching |

Offered and unused → **HIGH**. Not offered → **MEDIUM**, an accepted limit when the filter is the only query path and a two-tenant test runs in CI; never a fault nobody can fix. A split the project **declares** in writing, with a test that holds it, is graded against that. The full table: `@tenant-isolation-reviewer` § Grading the below-app layer.

A second layer that does nothing is worse than none, because people count on it.

## Proof

- **One two-tenant test per repository:** seed A and B, ask as A, zero of B. A's user with B's id, on read, update **and** delete → 404.
- Every way around the filter carries a written reason; without one it is a blocker. Data that is global on purpose is written down.
