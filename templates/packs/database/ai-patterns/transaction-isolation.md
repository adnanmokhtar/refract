---
name: transaction-isolation
description: "Pattern: Transaction Isolation + Locking"
kind: ai-pattern
pack: database
---

# Pattern: Transaction Isolation + Locking

> **Rule:** a value that is read, changed and written back is protected by an atomic statement, a row lock or a version check. Code that uses a stronger isolation level retries when the engine refuses it. Name the engine: the levels differ.

Where a transaction starts and ends in a service: the backend pack's `transaction-boundary`. Across services: outbox or saga, not a database lock.

## Choose the guard

| Case | Guard |
|---|---|
| Add or take from a number | one statement: `SET n = n - :d WHERE id = :id AND n >= :d`, then check that a row changed |
| Decide from the row, then write | `SELECT … FOR UPDATE`, decide, write |
| A person edits for minutes | a `version` column: `WHERE id = :id AND version = :v`; 0 rows means someone else won, so retry or answer 409 |
| A rule over several rows ("at least one on call") | SERIALIZABLE, or lock one shared row first. A snapshot does not see it |
| Workers taking jobs | `FOR UPDATE SKIP LOCKED` |
| Must not wait | `NOWAIT`, or a short lock timeout |
| Not a row (a rebuild, a cron job) | `pg_try_advisory_xact_lock`; MySQL `GET_LOCK` |

Few conflicts: version. Many: lock. **The affected-row check is the whole mechanism**: without it the version column does nothing.

## Isolation levels

| Level | Still lets through |
|---|---|
| READ COMMITTED (Postgres default) | changed re-reads, new rows, lost updates, write skew |
| REPEATABLE READ (InnoDB default) | write skew; on InnoDB also lost updates |
| SERIALIZABLE | nothing, but it refuses some transactions |

- **Postgres** REPEATABLE READ is a snapshot; a conflicting update fails with `40001`. SERIALIZABLE takes no extra waiting locks and also fails with `40001`.
- **InnoDB** REPEATABLE READ locks gaps between keys: more waiting, more deadlocks. A plain read then an update can still lose a write. Many teams use READ COMMITTED there for that reason; it does not carry over to Postgres.
- Deadlock: `40P01`; MySQL `1213`. Lock wait: `55P03`; `1205`.

## Retry the whole transaction

```
for attempt in 1..N:
  try: run_whole_transaction()
  catch 40001, 40P01, 1213:
    if attempt == N: raise
    sleep(backoff with jitter)
```

It runs from the top, so nothing inside may reach the outside world.

## Deadlocks

Two paths lock the same rows in different orders. Sort by id before locking, everywhere; a transfer locks the lower account first. Still retry: the engine picks a victim.

## Keep it short

An open transaction holds its locks, its connection, and every old row version since it began, on the whole database. No network call, no waiting for a person, no loop over thousands of rows. Set the lock timeout and the idle-in-transaction timeout. A missing index turns a row lock into many.

## One handle

Every statement inside runs on the transaction's own handle, passed down. A helper that uses the pool or the global client commits by itself, stays when the rest rolls back, and can wait for ever on a lock its own caller holds.

## Row locks by layer

TypeORM `setLock("pessimistic_write")` · Prisma raw `FOR UPDATE`, or a version field · SQLAlchemy `with_for_update()` · Django `select_for_update()` · Rails `with_lock` · Laravel `lockForUpdate()` · JPA `@Lock(PESSIMISTIC_WRITE)`, `@Version`.

Detector: `transaction-scan`. Money, stock and single-use values: the security pack's `logic-race-scan`, when installed.
