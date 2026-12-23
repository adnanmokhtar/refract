# Sequelize: the facts that change a database verdict

Versions are the ones each fact was checked on; read the installed version first.

## Per-element queries
- Per-element shape (the finding): association getter `await x.getItems()`, `findByPk` per element
- Fix primitive: `include`; `separate: true` on a to-many
- Lazy-load-raise / bulk runtime oracle: `logging` callback
- Query counter for the proof test: `logging: () => n++`

## Query shape
- Read with no cap (§1): `findAll()` with no `limit`
- Cap + keyset primitive (§1, §2, §8): `limit`, keyset on `[Op.gt]`
- Projection (§3): `attributes`
- Index-servable search (§4): `[Op.iLike]: '%q%'` needs trigram
- Existence (§6): `findOne({ attributes: ['id'] })`

## Indexes
- Indexes declared in: `index()` in the table builder / `.index()` / `indexes:`
- FK index created for you?: Postgres: no
- Dump the DDL the ORM really emits: `drizzle-kit generate`; read the migration SQL

## Constraints and types
- DB FK switched off by: `constraints: false` (v6; v7 `@sequelize/core`: `foreignKeyConstraints: false`) / no `.references()` / no `.references(() => …)`
- Default type of a timestamp (Postgres): Sequelize `DATE` → `TIMESTAMP WITH TIME ZONE` (v6 docs, read 2026-10-02); Knex and Drizzle: read the migration SQL
- Soft-delete scope · its escapes: `paranoid: true` · `paranoid: false`, raw
- Auto-sync switch (§8): `sync({ alter | force })` /: / `drizzle-kit push`

## Transactions
- Open · the handle every statement must use (§2): `sequelize.transaction(async (t) => …)`: every call needs `{ transaction: t }` unless `Sequelize.useCLS(ns)`
- After-commit hook (§1 fix): `t.afterCommit(fn)`
- Isolation · retry signal (§4): `isolationLevel` option
- Row lock · skip locked (§3, §5): `lock: t.LOCK.UPDATE`
- Savepoint source (§10): `findOrCreate` runs with savepoints

## Connections
- Pool max knob · default when unset: `pool.max` · 5
- Acquire timeout · default: `pool.acquire` · 30 s
- Statement / lock timeout knob: `dialectOptions` / role level
- Lifetime, validation: `pool.idle` · 10 s
- Replica routing: `replication: { read, write }`

## Migration runner
- Wraps by default: not verified
- Opt-out for a non-transactional statement: `addIndex(t, cols, { concurrently: true })`; read any `sequelize.transaction(` around it
- Read from (2026-10-02): source `query-generator.js`

## Migration linter
- Files: `migrations/*.ts`
- Linter + command: `migration-safety` lifts the SQL and runs squawk
- Blind to: SQL assembled at runtime → `syntax-error`; those files go to the read lane
