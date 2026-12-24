# Locks, schedulers, clocks and migration runners

Rows of [`broker-semantics.md`](../broker-semantics.md): how to cite one and what the tags mean is there.

## Locks, leases and leader election

- **LO1** Redis lock pattern: `SET k v NX PX <ms>`; release compares the value: **`DELEX key IFEQ value` (Redis ≥ 8.4)** or the GET-compare-DEL Lua script; a plain `DEL` can delete another client's lock. The page now tells users to implement **fencing tokens**, and notes expiry runs on the wall clock (RD4).
- **LO2** node-redlock: npm `latest` is **5.0.0-beta.2** (2022-03-06): `acquire(resources, ttl)`; `lock.extend(ms)` returns a **new** `Lock`; `using(resources, ttl, async (signal) => …)` auto-extends, and on a failed extension **fires the `AbortSignal`: the routine must check `signal.aborted`**; `retryCount: -1` = unbounded.
- **LO3** redis-py `Lock`: redis 8.1.0: **`timeout=None` default: the lock never expires**; `blocking=True` with `blocking_timeout=None` waits forever; `thread_local=True`; `with r.lock(…)` raises if not acquired; release is a Lua token compare; `extend()` raises on a lock with no timeout.
- **LO4** Redisson: Watchdog `lockWatchdogTimeout` 30 s renews while the JVM lives; **passing `leaseTime` disables the watchdog**; `tryLock(wait, lease, unit)` returns boolean; `RFencedLock` (`lockAndGetToken()`) exists, first version 3.19.0; `RedLock` deprecated. `[K?]`: the `leaseTime` rule (implied, not stated) and the 3.19.0 date.
- **LO5** ShedLock: 7.10.1: `lockAtMostFor` is the safety lease (a task past it may run twice); `lockAtLeastFor` the minimum hold; **assumes synchronised clocks** (`usingDbTime()` for JDBC); no fencing token.
- **LO6** go-redsync: v4.18.0: expiry 8 s · tries 32 · `Lock()` returns `error` · `Unlock()` / `Extend()` return `(bool, error)` with **`ErrLockAlreadyExpired`**: a `defer mutex.Unlock()` drops "the lock expired while you worked".
- **LO7** DistributedLock (.NET): madelson 2.8.3: `TryAcquire*` returns **null** when not acquired (default timeout 0); `HandleLostToken` signals a lost connection.
- **LO8** client-go leader election: v0.37.1: the package doc says it **does not guarantee that only one client acts as leader** (no fencing); requires `LeaseDuration > RenewDeadline > 1.2 × RetryPeriod`; tolerant of clock skew, not of skew *rate*.
- **LO9** etcd: v3.7.2: lease + `concurrency.Mutex`; the fencing token is the key's revision, checked with a `Txn(If(ModRevision …))`. `[K?]`
- **LO10** PostgreSQL advisory locks: Session locks (`pg_advisory_lock`, `pg_try_advisory_lock`) persist until unlocked or the session ends and ignore rollback; `pg_advisory_xact_lock` releases at transaction end. Through a pool, a session lock can be unlocked on another connection; a transaction-mode pooler hands the session to others. A session lock **stacks**: each acquisition needs its own unlock before it is released, and a session that already holds the lock always gets it again (re-entrant, at either level).

## Schedulers

- **SD1** @nestjs/schedule: 12.0.2: `SchedulerRegistry.addCronJob` / `addInterval` / `addTimeout` register with no `@Cron` text at the call site; `ScheduleModule.forRoot({ cronJobs, intervals, timeouts })` is the per-process off-switch.
- **SD2** sidekiq-scheduler: `cron` / `at` jobs dedupe across instances; **`every` / `interval` / `in` jobs are pushed once per host**.
- **SD3** Laravel scheduler: `onOneServer()` needs a shared cache store; closures need `->name()`; `withoutOverlapping()` lock expires after 24 h; a timezone schedule may run twice or not at all across DST.
- **SD4** gocron v2: 2.22.0: without `WithDistributedElector` / `WithDistributedLocker` every instance runs every job; `WithSingletonMode` is per process.
- **SD5** Temporal Schedules: Overlap policy default **Skip**; `AllowAll` permits concurrent runs; catch-up window default **1 year**.
- **SD6** Kubernetes CronJob: `concurrencyPolicy` default `Allow`; "approximately once": two Jobs or none are possible; `.spec.timeZone` stable since 1.27, `CRON_TZ` / `TZ` in the schedule rejected; **no `timeZone` → the kube-controller-manager process's zone** (UNREAD on a managed control plane).
- **SD7** Quartz, RedBeat: Quartz clusters only with a JDBC store and `isClustered=true`, node clocks within 1 s; celery-redbeat 2.4.2 takes its beat lock by default (`redbeat_lock_key = None` disables it).
- **SD8** In-process cron zone: `@nestjs/schedule` (6.1.3, 12.0.2) and npm `cron` 4.4.0: a `@Cron` with no `timeZone` fires in the **process zone** (`TZ`); unset or UTC runs in UTC (precedents/distributed.md § 35).

## Clocks

- **TM1** Go monotonic clock: `time.Now()` carries a monotonic reading used by `Sub`, `Since`, `Until`, `Before`, `After`, `Equal`, `Compare`; **stripped by `Round(0)`, `Truncate`, `AddDate`, `In`, `Local`, `UTC`; omitted by JSON, binary, text and gob encoding**: a time from another process compares on the wall clock.
- **TM2** Monotonic APIs: Node `performance.now()` / `process.hrtime.bigint()` · Java `System.nanoTime()` · Python `time.monotonic()` / `perf_counter()` · .NET `Stopwatch` / `Environment.TickCount64` · Go `time.Since(start)` with an in-process start. `[K]`
- **TM3** Wall-clock expiry: Redis expiry (RD4), ShedLock (LO5) and Quartz clustering (SD7) assume synchronised wall clocks.
- **TM4** Token time checks: node-jsonwebtoken `clockTolerance` 0 with seconds-based timestamps; PyJWT `leeway` 0; Spring Security 60 s; Microsoft.IdentityModel 5 min. Token checks are security's; DS keeps a skew note only. `[K?]`: the Spring and .NET values (secondary sources).

## Migration runners at boot

Cross-process lock at startup. **Yes** clears a startup migration on a lock-capable database behind a session-mode pooler or none; **No** and **Opt-in** stay candidates unless the run is a Job, an init container or a release step. Owner of the class: devops `deploy-safety-scan`.

- **MG1** Prisma Migrate (8.0.0-rc.22): **Yes** (PG `pg_advisory_lock`, 10 s timeout; off with `PRISMA_SCHEMA_DISABLE_ADVISORY_LOCK`).
- **MG2** Rails (main): **Yes** (`with_advisory_lock`, `ConcurrentMigrationError`; breaks under a transaction-mode pooler).
- **MG3** Flyway (docs): **Yes** (PG advisory lock; `postgresql.transactional.lock` default true).
- **MG4** Liquibase (master): **Yes** (`DATABASECHANGELOGLOCK` row; a killed process leaves it locked).
- **MG5** Knex (3.3.0): **Yes** (`knex_migrations_lock` row in a transaction).
- **MG6** golang-migrate (v4.20.1): **Yes** (PG `pg_advisory_lock`).
- **MG7** EF Core (≥ 9): **Yes** for `Migrate()`, `database update` and bundles (SQL scripts do not; SQLite's lock table can be abandoned). `[K?]`: Npgsql/Pomelo specifics.
- **MG8** goose (v3.29.0): **Opt-in** (`NewPostgresSessionLocker` passed to the Provider; default no lock).
- **MG9** MikroORM (migrations 7.2.5): **No** (no lock in the package).
- **MG10** TypeORM (1.1.2): **No** (a transaction, no lock).
- **MG11** Drizzle (drizzle-orm 0.45.4): **No** (reads the last row outside the transaction).
- **MG12** Sequelize + Umzug (umzug 3.8.3): **No** cross-host lock (`FileLocker` is per host).
- **MG13** Django (6.1.2): **No**.
- **MG14** Alembic (1.20.0): **No** (users add `pg_advisory_lock` in `env.py`).
