# Live lane

Only when a database is reachable. Before the first statement say `<host>/<db>`, read from what the app uses, and confirm it.

- **Production, or not known:** open `BEGIN READ ONLY; SET LOCAL statement_timeout = '5s'; SET LOCAL lock_timeout = '1s';` (MySQL `SET SESSION TRANSACTION READ ONLY; SET SESSION max_execution_time = 5000;`). Catalog and statistics reads and plain `EXPLAIN` only. Never `EXPLAIN ANALYZE` (it runs the statement), `ANALYZE`, `CREATE EXTENSION`, `hypopg`, any DDL, `pg_stat_reset`, or a server `SET`.
- **Non-production, once the user has confirmed it in this session:** also `EXPLAIN (ANALYZE, BUFFERS)` with writes inside `BEGIN … ROLLBACK`, `ANALYZE`, `hypopg`, seeding.
- An object that is missing prints `not run: <object> unavailable`, never a clean result.

Connect **as the application's role**: limits set on a role differ from the superuser's.

```sql
SHOW max_connections; SHOW superuser_reserved_connections; SHOW max_wal_senders;
SELECT count(*) AS other_clients FROM pg_stat_activity WHERE usename <> current_user;
SHOW statement_timeout; SHOW lock_timeout; SHOW idle_in_transaction_session_timeout;   -- transaction_timeout too on PG 17+
SELECT rolname, rolconfig FROM pg_roles WHERE rolconfig IS NOT NULL;                  -- ALTER ROLE … SET values
SELECT application_name, state, count(*) FROM pg_stat_activity GROUP BY 1, 2 ORDER BY 3 DESC;
SELECT now() - pg_last_xact_replay_timestamp() AS replica_lag;                       -- on each replica
```

MySQL: `SHOW VARIABLES WHERE Variable_name IN ('max_connections', 'wait_timeout', 'max_execution_time', 'innodb_lock_wait_timeout');` and `SELECT USER, COUNT(*) FROM information_schema.PROCESSLIST GROUP BY USER;`. PgBouncer console: `SHOW CONFIG;`, `SHOW POOLS;`.
