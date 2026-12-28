# Postgres 11 and later: the class of each statement

Every `ALTER TABLE` form takes a short exclusive lock to swap the definition, safe ones included (§6). Source: PostgreSQL 18 `ALTER TABLE` notes, read 2026-10-02.

- **`ADD COLUMN`, nullable or with a non-volatile default** (a constant, `now()`, `current_timestamp`): safe, no rewrite.
- **`ADD COLUMN` with a volatile default** (`clock_timestamp()`, `random()`, `gen_random_uuid()`), a STORED generated column, an identity or serial column: unsafe as written → safe-with-pattern: add with no default, `SET DEFAULT`, batched backfill. A PG 18 virtual generated column never rewrites.
- **`ADD COLUMN … NOT NULL` with no default, populated table**: fails on existing rows → nullable, backfill, then the next line.
- **`SET NOT NULL`**: safe-with-pattern: `CHECK (c IS NOT NULL) NOT VALID` → `VALIDATE` → `SET NOT NULL` (a valid CHECK skips the scan, PG ≥ 12). PG 18: `ADD CONSTRAINT … NOT NULL c NOT VALID` → `VALIDATE`.
- **`CREATE INDEX`**, GIN and GiST too: safe-with-pattern: `CONCURRENTLY`, outside any transaction, alone in its file. A failed build leaves an `INVALID` index, and `IF NOT EXISTS` does not repair it.
- **`UNIQUE` / `PRIMARY KEY`**: safe-with-pattern: `CREATE UNIQUE INDEX CONCURRENTLY` → `ADD CONSTRAINT … USING INDEX` (a PK on nullable columns first scans for NULLs).
- **`DROP INDEX` / `REINDEX`**: safe-with-pattern: the `CONCURRENTLY` form.
- **`ADD FOREIGN KEY` / `ADD CHECK`**: safe-with-pattern: `NOT VALID`, then `VALIDATE CONSTRAINT` in a separate transaction (`SHARE UPDATE EXCLUSIVE`, plus `ROW SHARE` on the referenced table).
- **`ALTER COLUMN TYPE`**: unsafe, except binary-coercible changes (widen or drop a `varchar` limit, `varchar ↔ text`, numeric precision up at the same scale, `timestamp ↔ timestamptz` with a UTC session). `int → bigint` always rewrites. A collation change still rebuilds indexes.
- **`RENAME`, `DROP COLUMN` / `DROP TABLE`**: safe for the lock; §4 decides.
- **Backfill**: safe-with-pattern: batched, outside the DDL transaction, throttled, resumable (§7).
- **`VACUUM FULL`, `CLUSTER`, `SET LOGGED/UNLOGGED`**: unsafe: `pg_repack` or `pg_squeeze`. PG 19 `REPACK (CONCURRENTLY)` is in beta.
