# Live lane

Before the first statement say `<host>/<db>`, read from what the app uses, and confirm it.

- **Production, or not known:** open `BEGIN READ ONLY; SET LOCAL statement_timeout = '5s'; SET LOCAL lock_timeout = '1s';` (MySQL `SET SESSION TRANSACTION READ ONLY; SET SESSION max_execution_time = 5000;`). Catalog and statistics reads and plain `EXPLAIN` only. Never `EXPLAIN ANALYZE` (it runs the statement), `ANALYZE`, `CREATE EXTENSION`, `hypopg`, any DDL, `pg_stat_reset`, or a server `SET`.
- **Non-production, once the user has confirmed it in this session:** also `EXPLAIN (ANALYZE, BUFFERS)` with writes inside `BEGIN … ROLLBACK`, `ANALYZE`, `hypopg`, seeding.
- A missing object prints `not run: <object> unavailable`, never a clean result.

Connect **as the application's role**: limits set on a role differ from the superuser's, and `SHOW` gives the value in force. Read:

- the budget: `max_connections`, `superuser_reserved_connections`, `max_wal_senders`, and who else is connected (`pg_stat_activity` by `usename`, `application_name`, `state`);
- the limits: `statement_timeout`, `lock_timeout`, `idle_in_transaction_session_timeout`, `transaction_timeout` (17+), and `pg_roles.rolconfig` for what `ALTER ROLE … SET` gave each role;
- the lag, on each replica: `now() - pg_last_xact_replay_timestamp()`;
- MySQL: `max_connections`, `wait_timeout`, `max_execution_time`, `innodb_lock_wait_timeout`; PgBouncer console: `SHOW CONFIG;`, `SHOW POOLS;`.
