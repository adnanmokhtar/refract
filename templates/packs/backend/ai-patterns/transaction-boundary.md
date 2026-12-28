---
name: transaction-boundary
description: "What belongs in one transaction, and which guard fits each rule under concurrent writers. Not for one statement, or work across services."
kind: pattern
pack: backend
---

# Pattern: Transaction boundary

> **Hard rule:** one transaction holds all the writes that must agree, and nothing else: no outside call, no queue, no slow read.

**Not for** one statement (already atomic), or work across services (outbox or saga, distributed-systems pack).

- The service opens it and passes the handle; repositories join it. A message is an outbox row in it, sent after the commit; an outside call comes after, safe to repeat.
- Read first, open late, close soon. The framework's managed form, so any error rolls back.
- Lock rows in one fixed order (by id). Retry a deadlock (`40P01`) or a serialization failure (`40001`) from the start, two or three times.

**Pick the guard by the rule it protects:**

| Rule | Guard |
|---|---|
| one row's own number (balance, stock) | one conditional `UPDATE … AND qty >= :n`, then count the rows |
| a row must not change between read and write | a version column; no row changed → 409 or 412 |
| a rule over rows you only read (quota, no overlap) | a constraint if one fits; else lock the parent row, or `SERIALIZABLE` with retry |
| a short, hot section where retries pile up | `SELECT … FOR UPDATE` with a lock timeout |
| a report from one moment | read-only `REPEATABLE READ`, kept short |

Raising the isolation level where one conditional `UPDATE` would do turns a tiny lock into aborted transactions. Proof: database `transaction-scan`.
