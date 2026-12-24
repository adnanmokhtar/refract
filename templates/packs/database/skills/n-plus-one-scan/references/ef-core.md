# EF Core, .NET: the facts that change a database verdict

Versions are the ones each fact was checked on; read the installed version first.

## Per-element queries
- Per-element shape (the finding): `FindAsync` / `FirstOrDefaultAsync` in `foreach`; lazy-loading proxies
- Fix primitive: `Include` / `ThenInclude`; `AsSplitQuery`
- Lazy-load-raise / bulk runtime oracle: `ConfigureWarnings(w => w.Throw(RelationalEventId.MultipleCollectionIncludeWarning))`
- Query counter for the proof test: `DbCommandInterceptor` counter

## Query shape
- Read with no cap (§1): `.ToListAsync()` with no `.Take()`
- Cap + keyset primitive (§1, §2, §8): `.Take()`, keyset `.Where(x => x.Id > c)`
- Projection (§3): `.Select(x => new { … })`
- Index-servable search (§4): `.Contains(q)` / `EF.Functions.ILike` (Npgsql) are infix matches: read the emitted SQL
- Existence (§6): `.AnyAsync()`, not `.CountAsync() > 0`

## Indexes
- Indexes declared in: `HasIndex`, `[Index]`
- FK index created for you?: **Yes**: "By convention, an index is created in each property … used as a foreign key" (EF Core docs, read 2026-10-02)
- Dump the DDL the ORM really emits: `dotnet ef migrations script`

## Constraints and types
- DB FK switched off by: `DisableForeignKeyConstraintWhenMigrating: true` / a scalar `…Id` with no navigation and no `HasForeignKey`
- Default type of a timestamp (Postgres): read the generated DDL
- Soft-delete scope · its escapes: `gorm.DeletedAt` · `Unscoped()`, `Raw` / `HasQueryFilter` · `IgnoreQueryFilters()`
- Auto-sync switch (§8): `AutoMigrate` at boot (additive) / `EnsureCreated()`

## Transactions
- Open · the handle every statement must use (§2): `await db.Database.BeginTransactionAsync(…)`; `SaveChanges` is one transaction by itself
- After-commit hook (§1 fix): after `CommitAsync`
- Isolation · retry signal (§4): the level argument; concurrency tokens → `DbUpdateConcurrencyException`
- Row lock · skip locked (§3, §5): raw `FOR UPDATE SKIP LOCKED`
- Savepoint source (§10): `SaveChanges` inside a user transaction creates a savepoint per call

## Connections
- Pool max knob · default when unset: `Maximum Pool Size` in the connection string (pooling is per connection string)
- Acquire timeout · default: `Timeout`
- Statement / lock timeout knob: `Command Timeout`; role level
- Lifetime, validation: `Connection Idle Lifetime`
