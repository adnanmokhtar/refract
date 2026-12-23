# Live lane

Only when a database is reachable. Before the first statement say `<host>/<db>`, read from what the app uses, and confirm it.

- **Production, or not known:** open `BEGIN READ ONLY; SET LOCAL statement_timeout = '5s'; SET LOCAL lock_timeout = '1s';` (MySQL `SET SESSION TRANSACTION READ ONLY; SET SESSION max_execution_time = 5000;`). Catalog and statistics reads and plain `EXPLAIN` only. Never `EXPLAIN ANALYZE` (it runs the statement), `ANALYZE`, `CREATE EXTENSION`, `hypopg`, any DDL, `pg_stat_reset`, or a server `SET`.
- **Non-production, once the user has confirmed it in this session:** also `EXPLAIN (ANALYZE, BUFFERS)` with writes inside `BEGIN … ROLLBACK`, `ANALYZE`, `hypopg`, seeding.
- An object that is missing prints `not run: <object> unavailable`, never a clean result.

Take parameter values from `pg_stats` or a captured query log, never invent them: plan one common and one rare value. A prepared statement's generic plan needs `EXPLAIN (GENERIC_PLAN)` (Postgres 16 or later).

```sql
-- L1. Statistics window (§5, and gate 3 for everything below). Under 30 days → §5 is blocked.
SELECT stats_reset, now() - coalesce(stats_reset, pg_postmaster_start_time()) AS window FROM pg_stat_database WHERE datname = current_database();
-- L2 (§1). FKs with no valid, non-partial index leading with their columns, and the child's row estimate.
SELECT c.conrelid::regclass AS child, c.conname, pg_get_constraintdef(c.oid) AS def, cl.reltuples::bigint AS est_rows
  FROM pg_constraint c JOIN pg_class cl ON cl.oid = c.conrelid
 WHERE c.contype = 'f' AND NOT EXISTS (
       SELECT 1 FROM pg_index i WHERE i.indrelid = c.conrelid AND i.indisvalid AND i.indpred IS NULL
          AND (string_to_array(i.indkey::text, ' ')::int2[])[1:cardinality(c.conkey)] @> c.conkey
          AND (string_to_array(i.indkey::text, ' ')::int2[])[1:cardinality(c.conkey)] <@ c.conkey)
 ORDER BY est_rows DESC;
-- L3 (§4). Left-prefix duplicates: same access method, no predicate, no expression, the shorter not constraint-backing.
SELECT a.indrelid::regclass AS tbl, a.indexrelid::regclass AS redundant, b.indexrelid::regclass AS covered_by
  FROM pg_index a JOIN pg_index b ON b.indrelid = a.indrelid AND b.indexrelid <> a.indexrelid
  JOIN pg_class ca ON ca.oid = a.indexrelid JOIN pg_class cb ON cb.oid = b.indexrelid
 WHERE ca.relam = cb.relam AND a.indpred IS NULL AND b.indpred IS NULL AND a.indexprs IS NULL AND b.indexprs IS NULL
   AND NOT a.indisunique AND a.indnatts = a.indnkeyatts AND a.indnkeyatts <= b.indnkeyatts   -- a shorter index with INCLUDE columns is not redundant
   AND (string_to_array(a.indkey::text, ' ')::int2[])[1:a.indnkeyatts] = (string_to_array(b.indkey::text, ' ')::int2[])[1:a.indnkeyatts]
   AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = a.indexrelid);
-- L4 (§4, §5). Invalid indexes (a failed CREATE INDEX CONCURRENTLY still costs writes), then never-scanned ones.
SELECT indexrelid::regclass FROM pg_index WHERE NOT indisvalid;
SELECT s.relname, s.indexrelname, s.idx_scan, pg_relation_size(s.indexrelid) AS bytes, i.indisunique,
       EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = s.indexrelid) AS backs_constraint
  FROM pg_stat_user_indexes s JOIN pg_index i USING (indexrelid) WHERE s.idx_scan = 0 ORDER BY bytes DESC;
-- L5 (§7). Write-hot tables: HOT share of updates and index count.
SELECT relname, n_tup_upd, n_tup_hot_upd, round(100.0 * n_tup_hot_upd / nullif(n_tup_upd, 0), 1) AS hot_pct,
       (SELECT count(*) FROM pg_index WHERE indrelid = s.relid) AS indexes
  FROM pg_stat_user_tables s ORDER BY n_tup_upd DESC LIMIT 20;
-- L6 (§8). Partitions × indexes per parent; slow-path locks per backend; LockManager waits (sample during load).
SELECT inhparent::regclass, count(*) AS partitions, (SELECT count(*) FROM pg_index WHERE indrelid = inhparent) AS parent_indexes
  FROM pg_inherits GROUP BY inhparent ORDER BY 2 DESC;
SELECT pid, count(*) FILTER (WHERE NOT fastpath) AS slow_path_locks, count(*) AS locks FROM pg_locks GROUP BY pid ORDER BY 2 DESC LIMIT 10;
SELECT count(*) FROM pg_stat_activity WHERE wait_event_type = 'LWLock' AND wait_event = 'LockManager';
```

MySQL: `sys.schema_unused_indexes` and `sys.schema_redundant_indexes` (after enough uptime: `SHOW GLOBAL STATUS LIKE 'Uptime'`), `information_schema.STATISTICS` for the index map, `EXPLAIN FORMAT=TREE <query>`. Supabase: `supabase db advisors`; each hit is a candidate.

Workload, for `/db-audit` (the top statements go to `@query-optimizer`):

```sql
-- before Postgres 13 the column is total_time; no extension: not run
SELECT queryid, calls, total_exec_time, mean_exec_time, rows, round((100 * total_exec_time / sum(total_exec_time) OVER ())::numeric, 1) AS pct FROM pg_stat_statements ORDER BY total_exec_time DESC LIMIT 20;
SELECT relname, seq_scan, seq_tup_read, idx_scan, n_live_tup FROM pg_stat_user_tables ORDER BY seq_tup_read DESC LIMIT 20;
-- MySQL
SELECT DIGEST_TEXT, COUNT_STAR, SUM_TIMER_WAIT, round(100 * SUM_TIMER_WAIT / sum(SUM_TIMER_WAIT) OVER (), 1) AS pct FROM performance_schema.events_statements_summary_by_digest ORDER BY SUM_TIMER_WAIT DESC LIMIT 20;
SELECT * FROM sys.statements_with_full_table_scans LIMIT 20;
```

Engine health, for `@database-optimizer`:

```sql
SELECT relname, n_live_tup, n_dead_tup, last_autovacuum FROM pg_stat_user_tables ORDER BY n_dead_tup DESC LIMIT 20;
SELECT datname, age(datfrozenxid) FROM pg_database;
-- MySQL has no vacuum and no dead-tuple bloat; free space inside tables is the question there
SELECT TABLE_NAME, DATA_LENGTH, DATA_FREE FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() ORDER BY DATA_FREE DESC;
```
