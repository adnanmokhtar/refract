# PostgreSQL reference

> PostgreSQL 14 to 18. Each major lives five years: read the project's from compose, Terraform or `SELECT version()`. Docs: https://www.postgresql.org/docs/current/

- **Types:** `uuid` (v7: `uuidv7()` from 18; before, in the app or an extension; `gen_random_uuid()` is v4) · `timestamptz`, never without zone · `text` when there is no real limit · `numeric(p,s)` for money · `jsonb` over `json` · `citext`, or a unique index on `lower(x)`, for case-blind keys.
- **Constraints:** real foreign keys; the referencing column gets **no** index by itself. CHECK is easier to change than a native enum. `UNIQUE … NULLS NOT DISTINCT` from 15.
- **Indexes:** `CREATE INDEX CONCURRENTLY`, outside a transaction. Partial (`WHERE status = 'active'`), covering (`INCLUDE`), GIN for `jsonb`, arrays and text, BRIN for huge append-only tables. From 18 a few-valued first column can be skipped: prove it with a plan.
- **See what runs:** `pg_stat_statements` (needs `shared_preload_libraries` and a restart), `EXPLAIN (ANALYZE, BUFFERS)`, `pg_stat_user_indexes`, `pg_stat_user_tables` (dead rows), `pg_stat_activity`.
- **Do not rely on `ctid`** in batches: it moves.
- **Changing a full table:** the `migration-safety` skill's `references/postgres-ddl.md`, and `ai/patterns/migrations.md`.
