# PostgreSQL reference

PostgreSQL 14 to 18. Each major lives five years: read the project's from compose, Terraform or `SELECT version()`.

- `uuidv7()` is built in from 18; before, make it in the app. `gen_random_uuid()` is v4.
- `UNIQUE` lets several NULLs in; `NULLS NOT DISTINCT` from 15.
- The referencing column of a foreign key gets **no** index by itself.
- From 18 an index with a few-valued first column can be skipped into: prove it with a plan.
- `pg_stat_statements` needs `shared_preload_libraries` and a restart. `total_time` became `total_exec_time` in 13.
- `ctid` moves: never batch by it.
- Changing a full table: the `migration-safety` skill's `references/postgres-ddl.md`, and `ai/patterns/migrations.md`.
