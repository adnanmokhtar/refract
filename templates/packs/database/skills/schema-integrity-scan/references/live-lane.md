# Live lane

Only when a database is reachable. Before the first statement say `<host>/<db>`, read from what the app uses, and confirm it.

- **Production, or not known:** open `BEGIN READ ONLY; SET LOCAL statement_timeout = '5s'; SET LOCAL lock_timeout = '1s';` (MySQL `SET SESSION TRANSACTION READ ONLY; SET SESSION max_execution_time = 5000;`). Catalog and statistics reads and plain `EXPLAIN` only. Never `EXPLAIN ANALYZE` (it runs the statement), `ANALYZE`, `CREATE EXTENSION`, `hypopg`, any DDL, `pg_stat_reset`, or a server `SET`.
- **Non-production, once the user has confirmed it in this session:** also `EXPLAIN (ANALYZE, BUFFERS)` with writes inside `BEGIN … ROLLBACK`, `ANALYZE`, `hypopg`, seeding.
- An object that is missing prints `not run: <object> unavailable`, never a clean result.

```sql
-- class 1: rows that already point at nothing (SQLite: PRAGMA foreign_key_check)
SELECT c.id FROM <child> c LEFT JOIN <parent> p ON p.id = c.<fk> WHERE c.<fk> IS NOT NULL AND p.id IS NULL LIMIT 20;
-- class 2: delete rules (a no action, r restrict, c cascade, n set null)
SELECT conrelid::regclass, confrelid::regclass, confdeltype FROM pg_constraint WHERE contype = 'f';
-- class 3: values that are already duplicated
SELECT <column>, count(*) FROM <table> GROUP BY 1 HAVING count(*) > 1 LIMIT 20;
-- classes 4, 5, 7: types
SELECT table_name, column_name, data_type FROM information_schema.columns WHERE table_schema NOT IN ('pg_catalog', 'information_schema') AND (data_type IN ('real', 'double precision', 'money', 'timestamp without time zone') OR column_name = 'id' AND data_type IN ('integer', 'smallint'));
-- class 7: how far each sequence is from its end
SELECT sequencename, last_value, max_value FROM pg_sequences;
```

MySQL, class 6: `SELECT @@sql_mode`. SQLite, class 1: `PRAGMA foreign_keys` on a connection opened by the app.
