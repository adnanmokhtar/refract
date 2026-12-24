---
name: migrations
description: "Pattern: Safe Migrations"
kind: ai-pattern
pack: database
---

# Pattern: Safe Migrations

> **Rule:** a migration can be undone (or an ADR says why not), does not block a table in use, works with the release that is still running, and was rehearsed on data of production's size.

Skip the ceremony for an empty database or a tool with a maintenance window.

## Before writing

- [ ] The lock **class** of each statement, from the engine's own page for this version. Never from a row count.
- [ ] A **lock timeout** in the file.
- [ ] Index built online, stated in the SQL. Postgres `CONCURRENTLY` runs outside any transaction, and most runners open one by default: use the opt-out.
- [ ] Schema, data and index changes in separate files.
- [ ] `down` really reverses.
- [ ] One order declared: before the app (additive changes) or after it (removals).
- [ ] The generated SQL was read. A generator turns a rename into a drop and an add.

## Expand-contract for breaking changes

Each step is its own deploy, safe if the next never ships.

| Change | Steps |
|---|---|
| **NOT NULL on a full table** | add it nullable · app writes it, reads with a fallback · fill in batches · app stops relying on the fallback · enforce (Postgres: `CHECK … NOT VALID`, `VALIDATE`, then `SET NOT NULL`) |
| **Rename** | add the new column · app writes both, reads new with fallback to old · fill · app reads new, still writes both · app uses new only · drop the old |
| **Type change** | as a rename, with the new type |
| **Drop** | app stops writing and reading it · prove nothing uses it (code, jobs, exports, other services) · wait one release · drop |

Renaming in one step makes every running copy of the old release fail until the deploy ends.

## Filling data

In batches, outside the schema transaction, able to resume, with a pause for replicas. Always with a WHERE, or finished rows are rewritten.

```sql
-- Postgres; repeat from a script until 0 rows
WITH batch AS (
  SELECT id FROM orders WHERE currency IS NULL
  LIMIT 1000 FOR UPDATE SKIP LOCKED
)
UPDATE orders SET currency = 'USD' WHERE id IN (SELECT id FROM batch);
```

## Index creation on populated tables

- **Postgres:** plain `CREATE INDEX` blocks writes (reads go on) until it is built. `CONCURRENTLY` does not. A failed build leaves an `INVALID` index: drop it and try again.
- **InnoDB:** a secondary index is built in place, with writes allowed. Say `ALGORITHM=INPLACE, LOCK=NONE` so an unsupported case fails instead of copying. `LOCK=NONE` is refused on a table with cascading keys; FULLTEXT and SPATIAL block writes.
- **gh-ost, pt-online-schema-change:** for a change that copies the table, a build that must pause or slow down, or replica lag. Not because "MySQL locks".

## The lock that is not in any class

Even an instant `ALTER` needs an exclusive lock for a moment. It waits behind the oldest open transaction, and every later query, reads included, waits behind it. The table is down for as long as that transaction runs.

So, every time: look for the blocker (`pg_stat_activity` by `xact_start`; `INNODB_TRX` by `trx_started`), bound the wait (`SET lock_timeout`; `SET SESSION lock_wait_timeout`, one year by default), and try again off-peak.

## Adding a column with a default

- **Postgres 11+:** a constant or `now()` rewrites nothing. A volatile default (`random()`, `gen_random_uuid()`, `clock_timestamp()`) rewrites the table.
- **InnoDB:** instant from 8.0.12, except on a compressed table, one with a FULLTEXT index, or one at its row-version limit (64; 255 from 9.1).
- **MariaDB:** read its own page.

Requiring the value is still a later step: old rows must be filled, and the running app does not send it yet.

## Never

Auto-sync outside development. Editing a file that was already applied. A long fill inside the deploy. A foreign key added with checks off and no orphan check. A time presented as measured when no rehearsal ran.

## Owners

Classes: `migration-safety` and its engine sheets. Timing: `migration-rehearsal`. Writing: `/add-migration`. Judging: `/migration-review`.
