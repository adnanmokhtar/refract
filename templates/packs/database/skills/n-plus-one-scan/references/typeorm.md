# TypeORM

Checked on 2026-10-02 against the versions named; read the installed one first. Server, pooler and linter facts: `engines.md`.

- **Per element:** a lazy relation is typed `Promise<T>`. `eager: true` loads on every `find*` and is ignored by the QueryBuilder. Counter: a custom `Logger.logQuery`.
- **Indexes:** none for `@ManyToOne` on Postgres. Real DDL: `typeorm schema:log -d <data-source>` against an **empty** database (it prints a diff).
- **Constraints, types:** `createForeignKeyConstraints: false` drops them. `@CreateDateColumn()` is `timestamp` without a zone. Soft delete is passed by `withDeleted` and raw `query()`. Dangerous: `synchronize: true`, `dropSchema: true`.
- **Transactions:** an injected repository or `dataSource.manager` inside the callback runs outside it. A `queryRunner` must be released. `@VersionColumn` is **not** checked by `save()`: compare and set by hand. Skip locked: `.setLock('pessimistic_write').setOnLocked('skip_locked')`.
- **Connections:** `pg.Pool` underneath: `max` 10; `connectionTimeoutMillis` 0 = **waits for ever**; `maxLifetimeSeconds` 0 = never recycled; `statement_timeout`, `lock_timeout` and `idle_in_transaction_session_timeout` are client config. TypeORM passes them in `extra`; the size is `poolSize` or `extra.max`. With `replication`, read which queries this version sends to a slave.
- **Migrations:** the **whole run** is one transaction (`migrationsTransactionMode: "all"`). Concurrent index: mode `"each"` or `"none"` with `transaction = false` on the class (1.1.1). `migration-safety` lifts the SQL out of the TypeScript; SQL built at run time comes back `syntax-error` and must be read by hand.
