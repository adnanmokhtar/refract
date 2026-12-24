# Postgres, MySQL, SQLite, PgBouncer: the facts that change a database verdict

Server-side facts. The class numbers are the detectors' own.

## Indexes
**Postgres (raw `REFERENCES`)**
- Indexes declared in: migrations / `*.sql`
- FK index created for you?: **No.** The docs call one "often a good idea"; nothing creates it
- Dump the DDL the ORM really emits: `pg_dump --schema-only` of a migrated scratch DB
**MySQL / MariaDB (InnoDB)**
- Indexes declared in: migrations
- FK index created for you?: **Yes.** It creates one leading with the FK columns, and may drop it later when a composite leading with them appears (`ai/patterns/indexing-strategy.md` § "Foreign keys — the engines differ, and the advice inverts"). §1 is `N/A`
- Dump the DDL the ORM really emits: `mysqldump --no-data`
**SQLite**
- Indexes declared in: migrations
- FK index created for you?: No. FKs are enforced only where `PRAGMA foreign_keys=ON`
- Dump the DDL the ORM really emits: `sqlite3 db .schema`

## Constraints and types
**Engines**
- DB FK switched off by: MySQL `foreign_key_checks = 0` (re-enabling does not validate existing rows), MyISAM ignores FKs; SQLite enforces FKs only on connections that ran `PRAGMA foreign_keys = ON`; Postgres 18 `NOT ENFORCED` (`precedents/data.md` § 27)
- Default type of a timestamp (Postgres): MySQL `TIMESTAMP` ends 2038-01-19 and converts by session `time_zone`; `DATETIME` does not

## Connections
**PgBouncer**
- Pool max knob · default when unset: `default_pool_size` · 20 per (db, user); `max_client_conn` · 100
- Acquire timeout · default: `query_wait_timeout` · 120 s
- Lifetime, validation: `server_idle_timeout`; `idle_transaction_timeout` · **0**
**MySQL server**
- Pool max knob · default when unset: `max_connections`
- Statement / lock timeout knob: `max_execution_time` (read-only `SELECT` only); `innodb_lock_wait_timeout` · 50 s
- Lifetime, validation: `wait_timeout` · 28,800 s: a pool lifetime must sit below it

## Migration runner
**Atlas**
- Wraps by default: per file
- Opt-out for a non-transactional statement: `-- atlas:txmode none`
- Read from (2026-10-02): research

## Migration linter
**Postgres SQL (Flyway, goose, golang-migrate, dbmate, Prisma, Drizzle, Supabase, Atlas)**
- Files: `*.sql`
- Linter + command: `squawk --pg-version=<major> <files>` (installed only: `node_modules/.bin`, then PATH; to enable: `npm i -D squawk-cli@2.66.0`)
- Blind to: size, wrapping it is not told about, goose `Down` sections, N-1
**MySQL, any runner**
- Linter + command: no free statement-level online-DDL linter: `atlas migrate lint` is Atlas Pro since v0.38; `spirit lint --source-dsn …` needs a live MySQL 8.0+ → the op-class table and grep 2a's `ALGORITHM=` read
- Blind to: everything the class table names
