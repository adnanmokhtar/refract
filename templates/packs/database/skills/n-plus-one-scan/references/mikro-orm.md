# MikroORM: the facts that change a database verdict

Versions are the ones each fact was checked on; read the installed version first.

## Per-element queries
- Per-element shape (the finding): Always an explicit call: `await x.rel.load()` / `.init()` / `.loadItems()` / `.loadCount()` / `.matching()`, `ref.load()`, `wrap(x).init()`, `em.findOne` / `em.find` / `em.count` per element. An unloaded `Collection` throws on `getItems()` and serializes as `[]` (6.6.16 source), so it never lazy-loads silently.
- Fix primitive: `populate: ['rel']` on the list query; `em.populate(list, ['rel'])`; `dataloader: DataloaderType.ALL` (default `NONE`) batches `Reference.load()` / `Collection.load()`. `loadStrategy` default: `joined` in 6, `balanced` in 7 (to-one joined, to-many select-in)
- Lazy-load-raise / bulk runtime oracle: per-request `debug: ['query']` log over the e2e suite
- Query counter for the proof test: `loggerFactory` that counts the `query` namespace

## Query shape
- Read with no cap (§1): `em.find(E, where)` with no `limit`; `findAll()`
- Cap + keyset primitive (§1, §2, §8): `limit` + `orderBy`; `em.findByCursor(E, where, { first, after, orderBy })`, which also runs a `count` unless `includeCount: false` (6.6.16)
- Projection (§3): `fields`, `exclude`, `@Property({ lazy: true })` on wide columns
- Index-servable search (§4): `$ilike: '%q%'` needs a `pg_trgm` GIN index; `$like: 'q%'` a pattern-ops or C-collation index
- Existence (§6): `em.findOne(E, where, { fields: ['id'] })`

## Indexes
- Indexes declared in: `@Index()` / `@Unique()` on the entity, `addSql()` in TS migrations
- FK index created for you?: **Postgres: no.** Read in `@mikro-orm/postgresql` 6.6.16 source on 2026-10-02: `indexForeignKeys()` returns `false`, so `@ManyToOne` gets no index. Other SQL drivers inherit `true`. 7.x is current: dump to confirm
- Dump the DDL the ORM really emits: `npx --no mikro-orm schema:create --dump`

## Constraints and types
- DB FK switched off by: `createForeignKeyConstraint: false` on the relation; `schemaGenerator.createForeignKeyConstraints: false` (both read in 6.6.16 source)
- Default type of a timestamp (Postgres): `Date` → `timestamptz` (6.6.16 source). 7.x defaults `forceUtcTimezone: true`, which shifts data written as local time on v6
- Soft-delete scope · its escapes: `@Filter` · `filters: false`, raw `em.execute` / `qb.raw` (raw carries no ORM filter)
- Auto-sync switch (§8): `getSchemaGenerator().updateSchema()`, `schema:update --run`

## Transactions
- Open · the handle every statement must use (§2): `em.transactional(cb)`: the callback gets a fork, and injected EMs follow the context. `@Transactional()` defaults to `REQUIRED` in 7 (`REQUIRES_NEW` in 6). Escape: raw `em.getConnection().execute(sql, params, method)` **without** `em.getTransactionContext()` as the fourth argument runs on another pooled connection
- After-commit hook (§1 fix): `afterTransactionCommit` subscriber event
- Isolation · retry signal (§4): `{ isolationLevel: IsolationLevel.SERIALIZABLE }`; `@Property({ version: true })` → `OptimisticLockError`
- Row lock · skip locked (§3, §5): `lockMode: LockMode.PESSIMISTIC_WRITE` (the enum, never a number); `PESSIMISTIC_PARTIAL_WRITE` = `for update skip locked`
- Savepoint source (§10): a nested `em.transactional` defaults to `NESTED`, which is a savepoint (7.2 docs). `flush()` wraps its changes in one transaction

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

## Migration runner
- Wraps by default: each migration (`transactional: true`) **and** the whole run in one master transaction (`allOrNothing: true`)
- Opt-out for a non-transactional statement: `isTransactional() { return false; }` **plus** `allOrNothing: false`. With the default, the build runs on another pooled connection while the master transaction stays open: it waits on the migrator's own session, or cannot see tables the batch created
- Read from (2026-10-02): docs 7.2; source v7.2.3 (`MigrationRunner.ts`, `AbstractMigrator.ts`); both failures recorded in a real 6.6 monorepo's migrator config

## Migration linter
- Files: `migrations/*.ts`
- Linter + command: `migration-safety` lifts the SQL and runs squawk
- Blind to: SQL assembled at runtime → `syntax-error`; those files go to the read lane
