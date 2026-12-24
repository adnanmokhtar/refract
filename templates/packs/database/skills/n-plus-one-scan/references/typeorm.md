# TypeORM: the facts that change a database verdict

Versions are the ones each fact was checked on; read the installed version first.

## Per-element queries
- Per-element shape (the finding): lazy relation typed `Promise<T>` awaited per element; `findOne*` / `findBy` per element; `eager: true` loads on every `find*` and is ignored by the QueryBuilder
- Fix primitive: `relations`, `leftJoinAndSelect`, `relationLoadStrategy: 'query'` for wide joins
- Lazy-load-raise / bulk runtime oracle: `logging: ['query']`
- Query counter for the proof test: custom `Logger.logQuery` counter

## Query shape
- Read with no cap (§1): `find()` / `findBy()` / `getMany()` with no `take`
- Cap + keyset primitive (§1, §2, §8): `take`, keyset `where: { id: MoreThan(cursor) }` ordered by id
- Projection (§3): `select`
- Index-servable search (§4): `ILike('%q%')` needs trigram
- Existence (§6): `findOne({ select: { id: true }, where })`

## Indexes
- Indexes declared in: `@Index()`, `queryRunner.query()`
- FK index created for you?: Postgres: no (`@ManyToOne` / `@JoinColumn`)
- Dump the DDL the ORM really emits: `typeorm schema:log -d <data-source>` against an empty scratch DB (it prints the diff against the live database, so only an empty one yields the full DDL)

## Constraints and types
- DB FK switched off by: `createForeignKeyConstraints: false`
- Default type of a timestamp (Postgres): `@CreateDateColumn()` → `timestamp` without tz (research catalog DB-07)
- Soft-delete scope · its escapes: `@DeleteDateColumn` · `withDeleted`, raw `query()`
- Auto-sync switch (§8): `synchronize: true`, `dropSchema: true`

## Transactions
- Open · the handle every statement must use (§2): `dataSource.transaction(async (manager) => …)`; `queryRunner.startTransaction()` (must `release()`). Escape: injected repositories or `dataSource.manager` inside the callback
- After-commit hook (§1 fix): none: run after the awaited call
- Isolation · retry signal (§4): `dataSource.transaction('SERIALIZABLE', cb)`. `@VersionColumn` is **not** checked by `save()`: compare-and-set by hand
- Row lock · skip locked (§3, §5): `.setLock('pessimistic_write')` + `.setOnLocked('skip_locked')`
- Savepoint source (§10): confirm in the query log

## Connections
**node-postgres (`pg.Pool`; Prisma 7 / TypeORM / MikroORM ride on it)**
- Pool max knob · default when unset: `max` · 10
- Acquire timeout · default: `connectionTimeoutMillis` · **0 = waits forever**
- Statement / lock timeout knob: client config `statement_timeout`, `lock_timeout`, `idle_in_transaction_session_timeout` (startup parameters)
- Lifetime, validation: `idleTimeoutMillis`; no max lifetime: recycle at the proxy
**TypeORM**
- Pool max knob · default when unset: `poolSize` / `extra.max` · `pg` default 10
- Acquire timeout · default: `extra.connectionTimeoutMillis`
- Statement / lock timeout knob: `extra.statement_timeout`; role level
- Replica routing: `replication: { master, slaves }`: read which queries the installed version sends to a slave

## Migration runner
- Wraps by default: the whole run (`migrationsTransactionMode: "all"`)
- Opt-out for a non-transactional statement: mode `"each"` or `"none"` plus `transaction = false` on the class
- Read from (2026-10-02): source 1.1.1 `MigrationInterface.ts`

## Migration linter
- Files: `migrations/*.ts`
- Linter + command: `migration-safety` lifts the SQL and runs squawk
- Blind to: SQL assembled at runtime → `syntax-error`; those files go to the read lane

## Drift tool
- Generate: `pnpm migration:generate -- src/migrations/<Name>`
