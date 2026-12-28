# Go: database/sql, GORM, goose, golang-migrate

Checked on 2026-10-02 against the versions named; read the installed one first. Server, pooler and linter facts: `engines.md`.

- **Per element:** GORM `Preload` is 1 + k queries, fine; `Joins` serves to-one only. Counter: `db.Callback().Query().After("gorm:query").Register(…)`.
- **Indexes:** none for a foreign key on Postgres. Real DDL: `AutoMigrate` on a scratch database, then `pg_dump`.
- **Constraints, types:** `DisableForeignKeyConstraintWhenMigrating: true` drops them. `gorm.DeletedAt` is passed by `Unscoped()` and `Raw`. `AutoMigrate` at boot only adds.
- **Transactions:** the escape is `db.` inside the callback. A nested `tx.Transaction` is a savepoint. Skip locked: `clause.Locking{Strength: "UPDATE", Options: "SKIP LOCKED"}`.
- **Connections:** `SetMaxOpenConns` 0 = **unlimited**; `SetMaxIdleConns` 2; `SetConnMaxLifetime` 0 = for ever. The wait for a connection ends only with the `ctx` deadline.
- **Migrations:** goose wraps each file; opt out with `-- +goose NO TRANSACTION`. golang-migrate on Postgres runs a file of several statements as one implicit transaction: put the concurrent index alone in its file.
