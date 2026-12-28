# GraphQL, tRPC, Ecto

Checked on 2026-10-02 against the versions named; read the installed one first. Server, pooler and linter facts: `engines.md`.

## GraphQL and tRPC

- **Per element:** a field resolver per parent that calls a repository. The DataLoader is **request-scoped**: at module level it serves one user's rows to the next. Spring: `@BatchMapping`; Ruby: graphql-batch. Counter: statements per operation.
- **Limit:** a `first:` or `limit:` argument needs a maximum on the server. A `totalCount` resolved on every page is a count per page: resolve it only when selected.
- **tRPC:** a procedure is an endpoint: look for a query per element inside it.

## Ecto

- **Per element:** no lazy loading: look for `Repo.get` or `Repo.preload` inside `Enum.map`. Counter: a handler on the repo's `:query` telemetry event.
- **Migrations:** each in a transaction, under a migration lock. Concurrent index: `@disable_ddl_transaction true`, `@disable_migration_lock true` and `concurrently: true`, all three. Linter: `mix excellent_migrations.check_safety`; it does not see raw SQL.
