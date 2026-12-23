# Migration locks and shutdown handlers, by tool

Open the row of the tool you found, not the page. Read its version from the lockfile: a lock fact holds only for the version it names. `[K]` and `[K?]` are not measured here: settle them with V227 before a finding rests on them.

## Migration runners

| Runner | Boot or CLI signal | Cross-process lock (versions, dates and sources: `broker-semantics.md` MG1–MG14 and [`precedents/performance.md`](../../../../../snippets/precedents/performance.md) § 77) |
|---|---|---|
| **MikroORM** | `getMigrator().up(`, `mikro-orm migration:up` | **none** — [V] 6.6.16 (umzug 3.8.2), source read and measured 2026-10-10; still none in migrations 7.2.5 (MG9, source 2026-10-14). No advisory lock, no lock table; umzug's opt-in `FileLocker` is not attached (and is per-filesystem anyway); `mikro_orm_migrations` has no unique key on `name`. Three concurrent `up()` on postgres:16 with the defaults (`transactional`, `allOrNothing`): **DML-only migration → applied 3 times, 3 rows**; DDL migration → 1 applied, 2 boots exit 1 (`relation … already exists`, or a duplicate key on the catalog), the restart is a no-op; first-ever run → 2 of 3 fail creating the table itself. Re-read on another major |
| Prisma | `prisma migrate deploy` | **waits 10 s** [V] (MG1): `pg_advisory_lock`; after the timeout the loser fails (P1002) and crash-loops on a long migration; `PRISMA_SCHEMA_DISABLE_ADVISORY_LOCK` removes it |
| TypeORM · Drizzle · Sequelize/umzug | `migrationsRun: true`, `.runMigrations()` · `migrate(db, …)`, `drizzle-kit migrate` · `db:migrate` | **none** [V] (MG10–MG12): TypeORM runs in a transaction with no lock; Drizzle reads the last applied row outside the transaction (a migration merged with an older timestamp is silently skipped); umzug's `FileLocker` is per host |
| Django · Alembic · Doctrine | `manage.py migrate` · `alembic upgrade` · `doctrine:migrations:migrate` | **none** [V] (MG13, MG14; Django #30490 wontfix; Doctrine: `precedents/performance.md` § 77). Alembic is cleared only by a `pg_advisory_lock` the project added in `env.py` (read it) |
| Knex · golang-migrate · EF Core ≥ 9 | `migrate:latest` · `migrate up` · `Database.Migrate()`, `dotnet ef database update`, a bundle | **waits** [V] (MG5–MG7): `knex_migrations_lock` row · `pg_advisory_lock` + dirty flag · the EF Core 9 lock. An EF Core SQL script takes no lock, its SQLite lock table can be abandoned, and EF Core < 9 has none |
| Flyway · Liquibase (Spring auto-run) | `spring.flyway/liquibase` on the classpath | **waits** [V] (MG3, MG4): PG advisory lock · `DATABASECHANGELOGLOCK` row, up to 5 min (a killed pod leaves it locked) |
| Rails | `db:migrate` / `db:prepare` | **fails fast** [V] (MG2): advisory lock; the others raise `ConcurrentMigrationError` and crash-loop instead of waiting; breaks under a transaction-mode pooler |
| Laravel | `artisan migrate --force` | **skips** with `--isolated` (cache mutex, `precedents/performance.md` § 77): a held or stale mutex (1 h default expiry) skips the migrations **and exits 0**, so the replica serves on an unmigrated schema; `--isolated=1` makes the skip exit non-zero. Without `--isolated`: none |
| goose | `goose up`, `goose.NewProvider` | **opt-in** [V] (MG8): `NewPostgresSessionLocker` passed to the Provider; default none |
| Ecto | `mix ecto.migrate`, a release `migrate/0` | `migration_lock` [K] |

Only **waits** clears "several processes run one migration", and only without a transaction-mode pooler in front. **Fails fast** turns the race into a crash loop. **Skips** leaves a copy serving on the old schema. **None**, and **opt-in** without its locker, stay candidates unless one job, an init step on one copy or a release phase runs the migration.

## Shutdown handlers

| Stack | The app has a handler when | Drain primitive |
|---|---|---|
| NestJS | `app.enableShutdownHooks()`, **or** a `process.on(<signal>, …)` that awaits `app.close()` (the hooks run either way; a loop over `['SIGTERM','SIGINT']` is the usual form). Neither → `onModuleDestroy` / `beforeApplicationShutdown` / `onApplicationShutdown` never run on SIGTERM | Fastify `app.close()`, `forceCloseConnections` [K?] |
| Node (Express, Fastify, Koa) | `process.on('SIGTERM', …)`, terminus / lightship / http-terminator / close-with-grace. With none, Node's default SIGTERM action exits at once [K] | `server.close()`, `closeIdleConnections()` |
| Python | gunicorn / uvicorn / hypercorn own SIGTERM (server-managed) | `graceful_timeout` / `--graceful-timeout`, `--timeout-graceful-shutdown` |
| Go | `signal.NotifyContext` / `signal.Notify(…, SIGTERM)` | `srv.Shutdown(ctx)` with a bounded ctx |
| JVM · .NET | Spring `server.shutdown=graceful` [K?] · `IHostApplicationLifetime` | `timeout-per-shutdown-phase` · `HostOptions.ShutdownTimeout` [K?] |
| Workers (BullMQ, Celery, Sidekiq) | a SIGTERM path to `worker.close()`; Celery warm shutdown; Sidekiq `-t` | in-flight job finishes or returns to the queue (precedents § 25) |
