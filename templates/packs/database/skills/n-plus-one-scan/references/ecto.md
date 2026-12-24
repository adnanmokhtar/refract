# Ecto: the facts that change a database verdict

Versions are the ones each fact was checked on; read the installed version first.

## Per-element queries
- Per-element shape (the finding): `Repo.get` / `Repo.preload` inside `Enum.map` (no lazy loading, so always explicit)
- Fix primitive: `Repo.preload(list, :assoc)`; `preload:` in the query
- Query counter for the proof test: a handler on the repo's `:query` telemetry event

## Migration runner
- Wraps by default: each migration, under a migration lock
- Opt-out for a non-transactional statement: `@disable_ddl_transaction true` + `@disable_migration_lock true` + `concurrently: true`
- Read from (2026-10-02): excellent_migrations danger types

## Migration linter
- Files: `priv/repo/migrations/*.exs`
- Linter + command: `mix excellent_migrations.check_safety`
- Blind to: raw SQL
