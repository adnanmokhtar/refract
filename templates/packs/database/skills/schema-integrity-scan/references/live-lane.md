# Live lane

Before the first statement say `<host>/<db>`, read from what the app uses, and confirm it.

- **Production, or not known:** open `BEGIN READ ONLY; SET LOCAL statement_timeout = '5s'; SET LOCAL lock_timeout = '1s';` (MySQL `SET SESSION TRANSACTION READ ONLY; SET SESSION max_execution_time = 5000;`). Catalog and statistics reads and plain `EXPLAIN` only. Never `EXPLAIN ANALYZE` (it runs the statement), `ANALYZE`, `CREATE EXTENSION`, `hypopg`, any DDL, `pg_stat_reset`, or a server `SET`.
- **Non-production, once the user has confirmed it in this session:** also `EXPLAIN (ANALYZE, BUFFERS)` with writes inside `BEGIN … ROLLBACK`, `ANALYZE`, `hypopg`, seeding.
- A missing object prints `not run: <object> unavailable`, never a clean result.

- §1: count the orphans of each reference with no foreign key. SQLite: `PRAGMA foreign_key_check`, and `PRAGMA foreign_keys` on a connection the app opened.
- §2: `pg_constraint.confdeltype` (a no action, r restrict, c cascade, n set null).
- §3: values already duplicated, per scope.
- §4, §5, §7: `information_schema.columns` for `real`, `double precision`, `money`, `timestamp without time zone`, and integer ids; `pg_sequences` (`last_value` against `max_value`) for how near the end is.
- §6, MySQL: `SELECT @@sql_mode`.
