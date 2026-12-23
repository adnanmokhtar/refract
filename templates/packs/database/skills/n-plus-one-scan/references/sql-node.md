# Drizzle, Knex, pg, mysql2: the facts that change a database verdict

Versions are the ones each fact was checked on; read the installed version first.

## Per-element queries
**Drizzle 0.45**
- Per-element shape (the finding): `db.select()…where(eq(…))`, `db.query.t.findFirst` per element
- Fix primitive: `inArray(t.id, ids)`; relational `with` (one SQL statement, so not N+1, but cap the children)
- Lazy-load-raise / bulk runtime oracle: `logger`
- Query counter for the proof test: `logger: { logQuery: () => n++ }`
**Knex / pg / mysql2**
- Per-element shape (the finding): `pool.query(…)`, `knex(t).where(…)` per element; a repository helper wrapping one
- Fix primitive: `whereIn`; `= ANY($1)` with an array
- Lazy-load-raise / bulk runtime oracle: `knex.on('query')`
- Query counter for the proof test: the same, or wrap `pool.query`

## Query shape
**Drizzle 0.45**
- Read with no cap (§1): `db.select().from(t)` with no `.limit()`
- Cap + keyset primitive (§1, §2, §8): `.limit()` + `where(gt(t.id, cursor))`
- Projection (§3): `select({ … })`, relational `columns`
- Index-servable search (§4): `ilike(col, '%q%')`
- Existence (§6): `.limit(1)`
**SQL / Knex / pg / mysql2**
- Read with no cap (§1): `SELECT … FROM` with no `LIMIT`
- Cap + keyset primitive (§1, §2, §8): `LIMIT` + `WHERE (created_at, id) < ($1, $2) ORDER BY created_at DESC, id DESC`
- Projection (§3): explicit column list
- Index-servable search (§4): `ILIKE '%q%'` → `pg_trgm` GIN; `lower(col) = $1` → index on `lower(col)`
- Existence (§6): `SELECT EXISTS (…)`, `LIMIT 1`

## Indexes
**Drizzle / Knex / Sequelize**
- Indexes declared in: `index()` in the table builder / `.index()` / `indexes:`
- FK index created for you?: Postgres: no
- Dump the DDL the ORM really emits: `drizzle-kit generate`; read the migration SQL

## Constraints and types
**Sequelize / Knex / Drizzle**
- DB FK switched off by: `constraints: false` (v6; v7 `@sequelize/core`: `foreignKeyConstraints: false`) / no `.references()` / no `.references(() => …)`
- Default type of a timestamp (Postgres): Sequelize `DATE` → `TIMESTAMP WITH TIME ZONE` (v6 docs, read 2026-10-02); Knex and Drizzle: read the migration SQL
- Soft-delete scope · its escapes: `paranoid: true` · `paranoid: false`, raw
- Auto-sync switch (§8): `sync({ alter | force })` /: / `drizzle-kit push`

## Transactions
**Drizzle / Knex / pg**
- Open · the handle every statement must use (§2): `db.transaction(async (tx) => …)`, `knex.transaction(async (trx) => …)`, `client.query('BEGIN')` on a checked-out client. Escape: `db.` / `knex(` / `pool.query` inside
- After-commit hook (§1 fix): after the awaited call
- Isolation · retry signal (§4): `isolationLevel` option / `SET TRANSACTION ISOLATION LEVEL`
- Row lock · skip locked (§3, §5): Knex `.forUpdate().skipLocked()`; raw `FOR UPDATE SKIP LOCKED`
- Savepoint source (§10): Drizzle nested `tx.transaction()` is a savepoint

## Connections
**node-postgres (`pg.Pool`; Prisma 7 / TypeORM / MikroORM ride on it)**
- Pool max knob · default when unset: `max` · 10
- Acquire timeout · default: `connectionTimeoutMillis` · **0 = waits forever**
- Statement / lock timeout knob: client config `statement_timeout`, `lock_timeout`, `idle_in_transaction_session_timeout` (startup parameters)
- Lifetime, validation: `idleTimeoutMillis`; no max lifetime: recycle at the proxy
**MikroORM 6 (Knex) / 7 (Kysely)**
- Pool max knob · default when unset: `pool: { min, max }` · the driver's default for the installed version
- Acquire timeout · default: 6: Knex `acquireConnectionTimeout` (Knex default 60 s)
- Statement / lock timeout knob: `driverOptions` connection startup parameters
- Lifetime, validation: `pool.idleTimeoutMillis`
- Replica routing: `replicas: [...]`; `preferReadReplicas` defaults to **true**: every read outside a transaction goes to a random replica, and `{ connectionType: 'write' }` forces the primary (7.2 docs)
**Knex 3**
- Pool max knob · default when unset: `pool.max` · 10 (min 2; the docs recommend `min: 0`)
- Acquire timeout · default: `acquireConnectionTimeout` · 60 s
- Statement / lock timeout knob: role level

## Migration runner
**Knex**
- Wraps by default: each migration
- Opt-out for a non-transactional statement: `exports.config = { transaction: false }`, or `disableTransactions`
- Read from (2026-10-02): knexjs.org migrations guide
**Prisma 7 / Drizzle**
- Wraps by default: not verified
- Opt-out for a non-transactional statement: run the file through the real runner on a scratch DB, then `SELECT indexrelid::regclass FROM pg_index WHERE NOT indisvalid;`. Prisma 8 (RC) runs a whole `db migrate` in one transaction: no `CONCURRENTLY`
- Read from (2026-10-02): research 2026-10-02

## Migration linter
**Postgres SQL (Flyway, goose, golang-migrate, dbmate, Prisma, Drizzle, Supabase, Atlas)**
- Files: `*.sql`
- Linter + command: `squawk --pg-version=<major> <files>` (installed only: `node_modules/.bin`, then PATH; to enable: `npm i -D squawk-cli@2.66.0`)
- Blind to: size, wrapping it is not told about, goose `Down` sections, N-1
**TS / JS (MikroORM, TypeORM, Knex, Sequelize)**
- Files: `migrations/*.ts`
- Linter + command: `migration-safety` lifts the SQL and runs squawk
- Blind to: SQL assembled at runtime → `syntax-error`; those files go to the read lane
