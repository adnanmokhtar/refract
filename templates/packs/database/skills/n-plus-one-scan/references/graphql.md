# GraphQL, tRPC

Checked on 2026-10-02 against the versions named; read the installed one first. Server, pooler and linter facts: `engines.md`.

- **Per element:** a field resolver per parent that calls a repository. The DataLoader is **request-scoped**: at module level it serves one user's rows to the next. Spring: `@BatchMapping`; Ruby: graphql-batch. Counter: statements per operation.
- **Limit:** a `first:` or `limit:` argument needs a maximum on the server. A `totalCount` resolved on every page is a count per page: resolve it only when selected.
- **tRPC:** a procedure is an endpoint: look for a query per element inside it.
