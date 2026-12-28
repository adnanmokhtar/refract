---
name: transaction-isolation
description: "Which guard fits a read-then-write, what each isolation level still lets through on Postgres and on InnoDB, which errors to retry, and how to keep transactions short and on one handle."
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
| A person edits for minutes | a `version` column in the WHERE; 0 rows means someone else won |
| A rule over several rows ("at least one on call") | SERIALIZABLE, or lock one shared row first. A snapshot does not see it |
| Workers taking jobs | `FOR UPDATE SKIP LOCKED` |
| Not a row (a rebuild, a cron job) | `pg_try_advisory_xact_lock`; MySQL `GET_LOCK` |

**The affected-row check is the whole mechanism**: without it the version column does nothing.

## Isolation levels

| Level | Still lets through |
|---|---|
| READ COMMITTED (Postgres default) | changed re-reads, new rows, lost updates, write skew |
| REPEATABLE READ (InnoDB default) | write skew; on InnoDB also lost updates |
| SERIALIZABLE | nothing, but it refuses some transactions |

- **Postgres** REPEATABLE READ is a snapshot; a conflicting update fails with `40001`. SERIALIZABLE takes no extra waiting locks and also fails with `40001`.
- **InnoDB** REPEATABLE READ locks gaps between keys: more waiting, more deadlocks. A plain read then an update can still lose a write. Many teams use READ COMMITTED there for that reason; it does not carry over to Postgres.
- Retry the **whole** transaction, bounded, with jitter, on `40001`, `40P01` (deadlock) and MySQL `1213`; nothing inside may reach the outside world. Lock wait: `55P03`; `1205`, which by default rolls back the statement only, not the transaction.

## Deadlocks

Two paths lock the same rows in different orders. Sort by id before locking, everywhere. Still retry.

## Keep it short

An open transaction holds its locks, its connection, and every old row version since it began, on the whole database. No network call, no waiting for a person, no loop over thousands of rows. A missing index turns a row lock into many.

## One handle

Every statement inside runs on the transaction's own handle, passed down. A helper that uses the pool or the global client commits by itself, stays when the rest rolls back, and can wait for ever on a lock its own caller holds.

Check: `transaction-scan`. Money, stock and single-use values: the security pack's `logic-race-scan`, when installed.
