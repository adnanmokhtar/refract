# Spring Data, JPA, Hibernate, Flyway: the facts that change a database verdict

Versions are the ones each fact was checked on; read the installed version first.

## Per-element queries
**Hibernate / JPA / Spring Data (Hibernate 6.6 / 7, Boot 4)**
- Per-element shape (the finding): lazy collection touched per element or by Jackson; `@ManyToOne` / `@OneToOne` are **EAGER by default**, so a JPQL list fans out into secondary selects; Spring Boot's `open-in-view` (on by default) runs lazy loads during serialization
- Fix primitive: `JOIN FETCH`, `@EntityGraph`, `@BatchSize` / `hibernate.default_batch_fetch_size`, DTO projections, `FetchType.LAZY`
- Lazy-load-raise / bulk runtime oracle: `hibernate.generate_statistics` (`getCollectionFetchCount()` > 0); `spring.jpa.open-in-view=false`
- Query counter for the proof test: hypersistence-utils `SQLStatementCountValidator.assertSelectCount(n)`; `getPrepareStatementCount()`
**GraphQL / tRPC (Nest `@ResolveField`, Apollo, Pothos, Strawberry / Graphene, graphql-ruby, gqlgen, Spring `@SchemaMapping`)**
- Per-element shape (the finding): a field resolver per parent that calls a repository
- Fix primitive: a **request-scoped** DataLoader (never a module singleton, which leaks rows across requests); graphql-batch; Spring `@BatchMapping`
- Query counter for the proof test: statements per operation. A tRPC procedure is an endpoint: §2 applies inside it

## Query shape
- Read with no cap (§1): `findAll()`; `List<T> findBy…` with no `Pageable`
- Cap + keyset primitive (§1, §2, §8): `Slice<T>` (no count query), `Page<T>` (runs one; Spring Data JPA docs), `Pageable`, `Limit`, `findFirst10By…`. A collection `JOIN FETCH` + `setMaxResults` pages **in memory** (`HHH90003004`)
- Projection (§3): DTO / interface projections
- Index-servable search (§4): a derived `…ContainingIgnoreCase` is an infix `like` on `upper(col)`
- Existence (§6): `existsBy…`

## Indexes
- Indexes declared in: `@Table(indexes = …)`, `@Index`
- FK index created for you?: Postgres: no (`@JoinColumn`)
- Dump the DDL the ORM really emits: `hbm2ddl` script output / Flyway SQL

## Constraints and types
- DB FK switched off by: `@ForeignKey(ConstraintMode.NO_CONSTRAINT)`
- Default type of a timestamp (Postgres): read the generated DDL; `hibernate.jdbc.time_zone`
- Soft-delete scope · its escapes: `@SQLRestriction` (`@Where` is gone in 7.x) · native queries
- Auto-sync switch (§8): `ddl-auto` / `hbm2ddl.auto` `update | create`

## Transactions
- Open · the handle every statement must use (§2): `@Transactional` (proxy: self-invocation and private methods bypass it; checked exceptions do not roll back), `TransactionTemplate`
- After-commit hook (§1 fix): `@TransactionalEventListener(phase = AFTER_COMMIT)`
- Isolation · retry signal (§4): `@Transactional(isolation = …)`; `@Version` → `ObjectOptimisticLockingFailureException`
- Row lock · skip locked (§3, §5): `@Lock(PESSIMISTIC_WRITE)`; native `FOR UPDATE SKIP LOCKED`
- Savepoint source (§10): `Propagation.NESTED`

## Connections
- Pool max knob · default when unset: `maximumPoolSize` · 10 (`minimumIdle` = max)
- Acquire timeout · default: `connectionTimeout` · 30 s
- Statement / lock timeout knob: role level; `options=-c statement_timeout=…` in the JDBC URL
- Lifetime, validation: `maxLifetime` 30 min, `keepaliveTime` 2 min; `leakDetectionThreshold` · 0 (off); `spring.jpa.open-in-view` · **true**
- Replica routing: `AbstractRoutingDataSource` + `@Transactional(readOnly = true)`

## Migration runner
- Wraps by default: per script, with a parser that runs a non-transactional statement outside one
- Opt-out for a non-transactional statement: `executeInTransaction=false` in `<script>.sql.conf`; mixing both kinds in one file needs `mixed`
- Read from (2026-10-02): flyway-core source 13.9.0

## Migration linter
- Files: `*.sql`
- Linter + command: `squawk --pg-version=<major> <files>` (installed only: `node_modules/.bin`, then PATH; to enable: `npm i -D squawk-cli@2.66.0`)
- Blind to: size, wrapping it is not told about, goose `Down` sections, N-1

## Drift tool
- Generate: write the `up`/`down` pair by hand
