---
name: migrations
description: "How to change a table in use: expand and contract step by step, filling data in batches, and the lock queue that takes a table down even for an instant change."
kind: ai-pattern
pack: database
---

# Pattern: Safe Migrations

> **Rule:** a migration can be undone (or an ADR says why not), does not block a table in use, works with the release that is still running, and was rehearsed on data of production's size.

What each statement locks, by engine and version: the sheets of the `migration-safety` skill. Never judge a lock from a row count.

## Every file

- A **lock timeout**.
- Schema, data and index changes apart. Postgres `CONCURRENTLY` runs outside any transaction, and most runners open one by default: use the opt-out.
- One order declared: before the app (additive changes) or after it (removals).
- The generated SQL was read: a generator turns a rename into a drop and an add.
- `down` really reverses. An applied file is never edited.

## Expand-contract for breaking changes

Each step is its own deploy, safe if the next never ships.

| Change | Steps |
|---|---|
| **NOT NULL on a full table** | add it nullable · app writes it, reads with a fallback · fill in batches · app stops relying on the fallback · enforce (Postgres: `CHECK … NOT VALID`, `VALIDATE`, then `SET NOT NULL`) |
| **Rename** | add the new column · app writes both, reads new with fallback to old · fill · app reads new, still writes both · app uses new only · drop the old |
| **Type change** | as a rename, with the new type |
| **Drop** | app stops writing and reading it · prove nothing uses it (code, jobs, exports, other services) · wait one release · drop |

## Filling data

In batches, outside the schema transaction, able to resume, with a pause for replicas. Always with a WHERE, or finished rows are rewritten.

```sql
-- Postgres; repeat from a script until 0 rows
WITH batch AS (SELECT id FROM orders WHERE currency IS NULL LIMIT 1000 FOR UPDATE SKIP LOCKED)
UPDATE orders SET currency = 'USD' WHERE id IN (SELECT id FROM batch);
```

`SKIP LOCKED` leaves the rows someone holds: count what is left before enforcing.

## The lock that is not in any class

Even an instant `ALTER` needs an exclusive lock for a moment. It waits behind the oldest open transaction, and every later query, reads included, waits behind it: the table is down for as long as that transaction runs.

So, every time: look for the blocker (`pg_stat_activity` by `xact_start`; `INNODB_TRX` by `trx_started`), bound the wait (`SET lock_timeout`; `SET SESSION lock_wait_timeout`, one year by default), and try again off-peak.
