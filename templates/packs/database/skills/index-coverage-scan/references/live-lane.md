# Live lane

Before the first statement say `<host>/<db>`, read from what the app uses, and confirm it.

- **Production, or not known:** open `BEGIN READ ONLY; SET LOCAL statement_timeout = '5s'; SET LOCAL lock_timeout = '1s';` (MySQL `SET SESSION TRANSACTION READ ONLY; SET SESSION max_execution_time = 5000;`). Catalog and statistics reads and plain `EXPLAIN` only. Never `EXPLAIN ANALYZE` (it runs the statement), `ANALYZE`, `CREATE EXTENSION`, `hypopg`, any DDL, `pg_stat_reset`, or a server `SET`.
- **Non-production, once the user has confirmed it in this session:** also `EXPLAIN (ANALYZE, BUFFERS)` with writes inside `BEGIN … ROLLBACK`, `ANALYZE`, `hypopg`, seeding.
- A missing object prints `not run: <object> unavailable`, never a clean result.

Take parameter values from `pg_stats` or a captured query log, never invent them: plan one common and one rare value. A prepared statement's generic plan needs `EXPLAIN (GENERIC_PLAN)` (Postgres 16 or later).

```sql
-- The statistics window comes first: under 30 days, §5 is blocked.
SELECT stats_reset, now() - coalesce(stats_reset, pg_postmaster_start_time()) AS window FROM pg_stat_database WHERE datname = current_database();
-- §1. FKs with no valid, non-partial index leading with their columns, and the child's row estimate.
SELECT c.conrelid::regclass AS child, c.conname, pg_get_constraintdef(c.oid) AS def, cl.reltuples::bigint AS est_rows
  FROM pg_constraint c JOIN pg_class cl ON cl.oid = c.conrelid
 WHERE c.contype = 'f' AND NOT EXISTS (
       SELECT 1 FROM pg_index i WHERE i.indrelid = c.conrelid AND i.indisvalid AND i.indpred IS NULL
          AND (string_to_array(i.indkey::text, ' ')::int2[])[1:cardinality(c.conkey)] @> c.conkey
          AND (string_to_array(i.indkey::text, ' ')::int2[])[1:cardinality(c.conkey)] <@ c.conkey)
 ORDER BY est_rows DESC;
-- §4. Left-prefix duplicates: same access method, no predicate, no expression, the shorter not constraint-backing.
SELECT a.indrelid::regclass AS tbl, a.indexrelid::regclass AS redundant, b.indexrelid::regclass AS covered_by
  FROM pg_index a JOIN pg_index b ON b.indrelid = a.indrelid AND b.indexrelid <> a.indexrelid
  JOIN pg_class ca ON ca.oid = a.indexrelid JOIN pg_class cb ON cb.oid = b.indexrelid
 WHERE ca.relam = cb.relam AND a.indpred IS NULL AND b.indpred IS NULL AND a.indexprs IS NULL AND b.indexprs IS NULL
   AND NOT a.indisunique AND a.indnatts = a.indnkeyatts AND a.indnkeyatts <= b.indnkeyatts   -- a shorter index with INCLUDE columns is not redundant
   AND (string_to_array(a.indkey::text, ' ')::int2[])[1:a.indnkeyatts] = (string_to_array(b.indkey::text, ' ')::int2[])[1:a.indnkeyatts]
   AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = a.indexrelid);
```

- §4: `pg_index.indisvalid = false`: a failed concurrent build still costs writes. §5: `pg_stat_user_indexes.idx_scan = 0`, less those a `pg_constraint.conindid` names.
- §7: `n_tup_hot_upd` over `n_tup_upd` in `pg_stat_user_tables`, beside the table's index count.
- §8: partitions times parent indexes (`pg_inherits`); locks not `fastpath` per backend in `pg_locks`; `LWLock` waits on `LockManager`, sampled during load.
- MySQL: `sys.schema_unused_indexes` and `sys.schema_redundant_indexes`, after enough `Uptime`; `EXPLAIN FORMAT=TREE`. Supabase: `supabase db advisors`, each hit a candidate.

For `/db-audit`: the top 20 of `pg_stat_statements` by share of `total_exec_time` (`total_time` before Postgres 13), or of `events_statements_summary_by_digest`, go to `@query-optimizer`. Dead rows with `last_autovacuum`, and `age(datfrozenxid)`, go to `@database-optimizer`; MySQL has neither, the question there is `DATA_FREE`.
