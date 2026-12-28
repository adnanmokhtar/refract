# EF Core

Checked on 2026-10-02 against the versions named; read the installed one first. Server, pooler and linter facts: `engines.md`.

- **Per element:** lazy-loading proxies load on access. Two collection includes multiply rows: `AsSplitQuery`, and `ConfigureWarnings(w => w.Throw(RelationalEventId.MultipleCollectionIncludeWarning))` proves it. Counter: a `DbCommandInterceptor`.
- **Search:** `.Contains(q)` and `EF.Functions.ILike` are infix matches: read the emitted SQL.
- **Indexes:** a foreign-key property gets one by convention. Real DDL: `dotnet ef migrations script`.
- **Constraints, types:** a scalar `…Id` with no navigation and no `HasForeignKey` has no foreign key. `HasQueryFilter` is passed by `IgnoreQueryFilters()`. `EnsureCreated()` bypasses migrations.
- **Transactions:** `SaveChanges` is one transaction; inside yours, each call opens a savepoint. A concurrency token raises `DbUpdateConcurrencyException`.
- **Connections:** pooling is **per connection string**, so one string per tenant is one pool per tenant. `Maximum Pool Size`, `Timeout` (acquire), `Command Timeout`, `Connection Idle Lifetime`.
