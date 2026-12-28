# Ecto

Checked on 2026-10-02 against the versions named; read the installed one first. Server, pooler and linter facts: `engines.md`.

- **Per element:** no lazy loading: look for `Repo.get` or `Repo.preload` inside `Enum.map`. Counter: a handler on the repo's `:query` telemetry event.
- **Migrations:** each in a transaction, under a migration lock. Concurrent index: `@disable_ddl_transaction true`, `@disable_migration_lock true` and `concurrently: true`, all three. Linter: `mix excellent_migrations.check_safety`; it does not see raw SQL.
