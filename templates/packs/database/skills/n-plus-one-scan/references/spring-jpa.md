# Spring Data, JPA, Hibernate, Flyway

Checked on 2026-10-02 against the versions named; read the installed one first. Server, pooler and linter facts: `engines.md`.

- **Per element:** `@ManyToOne` and `@OneToOne` are **EAGER by default**, so a JPQL list fans out into extra selects. `spring.jpa.open-in-view` is **on by default**: lazy loads run during serialization, and the connection is held for the whole request. Batch: `hibernate.default_batch_fetch_size`. Counter: hypersistence-utils `SQLStatementCountValidator.assertSelectCount(n)`, or `hibernate.generate_statistics`.
- **Limit:** `Page<T>` runs a count, `Slice<T>` does not. A collection `JOIN FETCH` with `setMaxResults` pages **in memory** (`HHH90003004`).
- **Search:** `…ContainingIgnoreCase` is an infix `like` on `upper(col)`: an index on `lower(col)` does not serve it.
- **Indexes:** none for `@JoinColumn` on Postgres.
- **Constraints, types:** `ConstraintMode.NO_CONSTRAINT` drops the foreign key. `hibernate.jdbc.time_zone` decides the stored time. `@SQLRestriction` (`@Where` is gone in 7) is passed by native queries. Dangerous: `ddl-auto` `update` or `create`.
- **Transactions:** `@Transactional` works through a proxy: a self-call and a private method bypass it, and a checked exception does **not** roll back. After commit: `@TransactionalEventListener(phase = AFTER_COMMIT)`. `@Version` raises `ObjectOptimisticLockingFailureException`.
- **Connections:** Hikari: `maximumPoolSize` 10, `connectionTimeout` 30 s, `maxLifetime` 30 min, `keepaliveTime` 2 min, `leakDetectionThreshold` 0 (off). Limits: `options=-c statement_timeout=…` in the JDBC URL. A replica is chosen by `AbstractRoutingDataSource`, usually on `readOnly = true`.
- **Migrations:** Flyway wraps each script and runs a non-transactional statement outside by itself; `executeInTransaction=false` in `<script>.sql.conf` forces it, and both kinds in one file need `mixed` (13.9.0).
