# Go, GORM, goose, golang-migrate: the facts that change a database verdict

Versions are the ones each fact was checked on; read the installed version first.

## Per-element queries
**Mongoose 9**
- Per-element shape (the finding): `findById`, per-document `populate` per element
- Fix primitive: `populate` on the list query; `$in`
- Lazy-load-raise / bulk runtime oracle: `mongoose.set('debug', fn)`
- Query counter for the proof test: debug-function counter
**GORM v1.31**
- Per-element shape (the finding): `db.First` / `Find` / `Take` per element in a `range` loop
- Fix primitive: `Preload` (1 + k queries, which is fine), `Joins` (to-one only), `Where("id IN ?", ids)`
- Lazy-load-raise / bulk runtime oracle: logger at Info
- Query counter for the proof test: `db.Callback().Query().After("gorm:query").Register(…)`; go-sqlmock expectations

## Query shape
**Mongoose 9**
- Read with no cap (§1): `find({})` with no `.limit()`
- Cap + keyset primitive (§1, §2, §8): `.limit()`, `_id` range
- Projection (§3): `.select()`, `.lean()`
- Index-servable search (§4): an unanchored or `i`-flag `$regex` cannot use an index range efficiently
- Existence (§6): `exists()`
**GORM v1.31**
- Read with no cap (§1): `Find(&rows)` with no `Limit`
- Cap + keyset primitive (§1, §2, §8): `Limit`, keyset `Where("id > ?", c)`, `FindInBatches`
- Projection (§3): `Select("a", "b")`
- Index-servable search (§4): `Where("name ILIKE ?", "%"+q+"%")`
- Existence (§6): `Limit(1).Find`

## Indexes
- Indexes declared in: `gorm:"index"` tags
- FK index created for you?: Postgres: no
- Dump the DDL the ORM really emits: `AutoMigrate` against a scratch DB, then `pg_dump`

## Constraints and types
- DB FK switched off by: `DisableForeignKeyConstraintWhenMigrating: true` / a scalar `…Id` with no navigation and no `HasForeignKey`
- Default type of a timestamp (Postgres): read the generated DDL
- Soft-delete scope · its escapes: `gorm.DeletedAt` · `Unscoped()`, `Raw` / `HasQueryFilter` · `IgnoreQueryFilters()`
- Auto-sync switch (§8): `AutoMigrate` at boot (additive) / `EnsureCreated()`

## Transactions
- Open · the handle every statement must use (§2): `db.BeginTx(ctx, opts)` + `defer tx.Rollback()`; `db.Transaction(func(tx *gorm.DB) error {…})`. Escape: `db.` inside
- After-commit hook (§1 fix): after `Commit()`
- Isolation · retry signal (§4): `sql.TxOptions{Isolation: sql.LevelSerializable}`
- Row lock · skip locked (§3, §5): `FOR UPDATE SKIP LOCKED`; GORM `clause.Locking{Strength: "UPDATE", Options: "SKIP LOCKED"}`
- Savepoint source (§10): a nested GORM `tx.Transaction`

## Connections
- Pool max knob · default when unset: `SetMaxOpenConns` · **0 = unlimited**; `SetMaxIdleConns` · 2
- Acquire timeout · default: `context.WithTimeout` per call
- Statement / lock timeout knob: role level + `ctx` deadlines
- Lifetime, validation: `SetConnMaxLifetime` · 0 (forever)
- Replica routing: GORM `dbresolver`

## Migration runner
- Wraps by default: goose: each file; golang-migrate (PG): a multi-statement file runs as one implicit transaction
- Opt-out for a non-transactional statement: goose `-- +goose NO TRANSACTION`; golang-migrate: the statement alone in its file
- Read from (2026-10-02): goose README v3.28.0; postgres driver README v4.20.1

## Migration linter
- Files: `*.sql`
- Linter + command: `squawk --pg-version=<major> <files>` (installed only: `node_modules/.bin`, then PATH; to enable: `npm i -D squawk-cli@2.66.0`)
- Blind to: size, wrapping it is not told about, goose `Down` sections, N-1

## Drift tool
- Generate: write the `up`/`down` pair by hand
