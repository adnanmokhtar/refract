# Live lane

Before the first statement say `<host>/<db>`, read from what the app uses, and confirm it.

- **Production, or not known:** open `BEGIN READ ONLY; SET LOCAL statement_timeout = '5s'; SET LOCAL lock_timeout = '1s';` (MySQL `SET SESSION TRANSACTION READ ONLY; SET SESSION max_execution_time = 5000;`). Catalog and statistics reads and plain `EXPLAIN` only. Never `EXPLAIN ANALYZE` (it runs the statement), `ANALYZE`, `CREATE EXTENSION`, `hypopg`, any DDL, `pg_stat_reset`, or a server `SET`.
- **Non-production, once the user has confirmed it in this session:** also `EXPLAIN (ANALYZE, BUFFERS)` with writes inside `BEGIN … ROLLBACK`, `ANALYZE`, `hypopg`, seeding.
- A missing object prints `not run: <object> unavailable`, never a clean result.

- §1, §6: the longest open transactions and their wait events: `pg_stat_activity` by `xact_start`; MySQL `information_schema.INNODB_TRX` by `trx_started`.
- §3: `pg_stat_database.deadlocks` since `stats_reset`; who blocks whom now, `pg_blocking_pids(pid)`, `sys.innodb_lock_waits`. `SHOW ENGINE INNODB STATUS\G` holds the latest deadlock only. Postgres logs lock waits only when `log_lock_waits` is on.
- §9: in `pg_stat_statements`, updates with `rows <= calls`, by calls.
- §10: `pg_stat_activity.wait_event ILIKE 'Subtrans%'`, on the replicas too.
