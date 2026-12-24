# Live lane

Only when a database is reachable. Before the first statement say `<host>/<db>`, read from what the app uses, and confirm it.

- **Production, or not known:** open `BEGIN READ ONLY; SET LOCAL statement_timeout = '5s'; SET LOCAL lock_timeout = '1s';` (MySQL `SET SESSION TRANSACTION READ ONLY; SET SESSION max_execution_time = 5000;`). Catalog and statistics reads and plain `EXPLAIN` only. Never `EXPLAIN ANALYZE` (it runs the statement), `ANALYZE`, `CREATE EXTENSION`, `hypopg`, any DDL, `pg_stat_reset`, or a server `SET`.
- **Non-production, once the user has confirmed it in this session:** also `EXPLAIN (ANALYZE, BUFFERS)` with writes inside `BEGIN … ROLLBACK`, `ANALYZE`, `hypopg`, seeding.
- An object that is missing prints `not run: <object> unavailable`, never a clean result.

```sql
-- §1, §6: the longest open transactions and what they wait on
SELECT pid, application_name, state, now() - xact_start AS xact_age, wait_event_type, wait_event, left(query, 80)
  FROM pg_stat_activity WHERE xact_start IS NOT NULL ORDER BY xact_age DESC LIMIT 20;
-- §3: deadlocks since the stats reset, then who blocks whom right now
SELECT datname, deadlocks, stats_reset FROM pg_stat_database WHERE datname = current_database();
SELECT pid, pg_blocking_pids(pid) AS blocked_by, wait_event_type, wait_event, left(query, 80)
  FROM pg_stat_activity WHERE cardinality(pg_blocking_pids(pid)) > 0;
-- §9: single-row updates by call count (needs pg_stat_statements)
SELECT calls, rows, round(mean_exec_time::numeric, 2) AS mean_ms, left(query, 100) FROM pg_stat_statements
 WHERE query ILIKE 'update%' AND rows <= calls ORDER BY calls DESC LIMIT 20;
-- §10: subtransaction pressure (run on the replicas too)
SELECT wait_event, count(*) FROM pg_stat_activity WHERE wait_event ILIKE 'Subtrans%' GROUP BY 1;
```

MySQL: `SELECT trx_id, trx_started, trx_state, left(trx_query, 80) FROM information_schema.INNODB_TRX ORDER BY trx_started LIMIT 20;`, `SELECT * FROM sys.innodb_lock_waits;`, `SHOW ENGINE INNODB STATUS\G` (the latest deadlock only). Postgres logs lock waits only when `log_lock_waits` is on.
