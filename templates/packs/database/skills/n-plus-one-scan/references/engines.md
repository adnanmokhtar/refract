# Postgres, MySQL, SQLite, PgBouncer: server and linter facts

Checked on 2026-10-02.

## Indexes

- **Postgres** creates none for a foreign key. The catalog of a migrated scratch database: `pg_dump --schema-only`.
- **MySQL, MariaDB (InnoDB)** create one, and may drop it later when a composite index leads with the same columns: `ai/patterns/indexing-strategy.md` § "Foreign keys — the engines differ, and the advice inverts". The missing-foreign-key-index class is `N/A`.
- **SQLite** creates none.

## Constraints and types

- MySQL `foreign_key_checks = 0`: switching it on again checks no existing row. MyISAM ignores foreign keys. SQLite enforces them only on a connection that ran `PRAGMA foreign_keys = ON`. Postgres 18 has `NOT ENFORCED` (`precedents/data.md` § 27).
- MySQL `TIMESTAMP` ends on 2038-01-19 and converts by the session's `time_zone`; `DATETIME` does neither.

## Connections

- **PgBouncer:** `default_pool_size` 20 per (database, user), `max_client_conn` 100, `query_wait_timeout` 120 s, `idle_transaction_timeout` 0 (never).
- **MySQL:** `max_execution_time` stops a read-only `SELECT` only; `innodb_lock_wait_timeout` 50 s; `wait_timeout` 28,800 s, and the pool's connection lifetime must be below it.

## Migration linters

- **Postgres SQL files:** `squawk --pg-version=<major> <files>`, from `node_modules/.bin`, then PATH, never downloaded in a run; the project adds it with `npm i -D squawk-cli@2.66.0`. It does not know the table's size, a runner's wrapping it was not told about, goose `Down` sections, or whether the running release still needs the column.
- **MySQL:** no free linter reads online DDL one statement at a time. `atlas migrate lint` is paid since v0.38; `spirit lint --source-dsn …` needs a live MySQL 8.0+. Use the class table of `migration-safety` and its detector's `ALGORITHM=` lines.
- **Atlas** wraps each file; opt out with `-- atlas:txmode none`.
