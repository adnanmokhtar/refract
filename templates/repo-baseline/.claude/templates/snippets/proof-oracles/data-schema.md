# Proof oracles: data, schema and migrations (locks, compatibility, rollback, constraints, retention)

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Real ORM, real engine in a container: SQLite or a fake hides the race, the lock and the plan. Seed at the production growth class. Settled questions: [`../precedents/data.md`](../precedents/data.md).

## Oracles

- **Constraint rejection** (V6, V20, V21): a raw write as the app role is rejected with the constraint's SQLSTATE
- **Round-trip** (V13, V14, V15): `up → down → up` leaves a zero schema diff and the data intact
- **Value vectors** (V18, V19, V21): fixed and property-based vectors on money, time and id boundaries give the specified result

## Constraint rejection

**Fails first when** a raw write that skips the ORM's validation **succeeds**. SQLSTATEs: `23502` not-null, `23503` FK, `23505`
unique, `23514` check, `23P01` exclusion. Assert the code, not "some error": pgx `*pgconn.PgError.Code`, node-postgres `.code`,
JDBC the cause's `getSQLState()`, PDO `$e->errorInfo[0]`; MikroORM throws `UniqueConstraintViolationException` and its FK,
not-null and check siblings.

Write through a path that skips validation: Rails `insert_all` and `update_all`, Django `bulk_create` and `QuerySet.update()`,
`insertMany`, bulk import, raw SQL.

## Lock budget

**Fails first when** a long reader holds `ACCESS SHARE`, the migration queues for its `ACCESS EXCLUSIVE`, and an ordinary
`SELECT` queues behind the migration past the budget.

```text
session A  BEGIN; SELECT 1 FROM orders LIMIT 1;          -- a long reader; hold it open
session B  run the migration under test through the project's runner, with production settings
session C  SET statement_timeout = '<budget>'; SELECT count(*) FROM orders;   -- must succeed
pass:      B fails fast with 55P03 (lock_not_available) under its lock_timeout and C succeeds
fail:      B waits, C times out behind it (57014): the lock queue, not the DDL, took the table
```

Session B goes through the runner, never the SQL pasted by hand: the runner sets the transaction and the timeout (MikroORM
`orm.migrator.up()`; `getMigrator()` is gone in v7). Static help: `eugene trace` runs a script in a transaction and reports the
locks each statement takes; squawk names the rule. A table rewrite needs the timed rehearsal on a restored copy:
`migration-rehearsal` (database pack).

## Compatibility (N-1)

**Fails first when** the previous release's suite fails against the migrated schema.

```bash
git worktree add ../prev "$(git describe --tags --abbrev=0)"
# migrate the test database with the NEW migrations, then run the OLD suite against it
(cd ../prev && DATABASE_URL="$TEST_DATABASE_URL" npm test)
```

The reverse order (new code against the old schema) is the code-first variant.

## Round-trip

**Fails first when** `up → down → up` leaves a schema diff, or the down step loses data it claims to keep. `pg_dump --schema-only
--no-owner` before, one step down and up with the project's runner, dump again: the diff is empty, and row counts or checksums of
the touched tables agree.

Drift alone: MikroORM `migration:check`, Django `makemigrations --check --dry-run`, Prisma `migrate diff … --exit-code`. A runner
with no down step makes the class forward-only by policy (`precedents/data.md § 16`) and this oracle `N/A`.

## Class variants

### V11. Blocking DDL: lock budget under load

- **Proof**: Under concurrent load no statement waits on the migration longer than the budget
- each statement separately: one safe statement does not clear the file
- production-scale rows: an empty dev table hides a rewrite
- a long reader holding `ACCESS SHARE` when the DDL arrives: with `lock_timeout` the migration must fail fast
- `CREATE INDEX CONCURRENTLY` interrupted leaves an `INVALID` index; the re-run must drop and recreate it
- MySQL: an open transaction holding the metadata lock; `ALGORITHM=INSTANT` or `INPLACE, LOCK=NONE` spelled out, so an unsupported change errors instead of copying

### V12. Backward-incompatible schema change: compatibility (N-1)

- **Proof**: The previous release's suite passes against the new schema
- a renamed or dropped column or table that ORM schema caches and explicit column lists still name
- `NOT NULL` added while old code inserts without the column; a changed default (Rails omits default-valued columns from `INSERT`)
- an enum value removed or renamed; a narrowed type; a new FK or CHECK that rows written by old code violate
- code-first order: new code against the old schema

### V13. Backfill / data migration: run on a production-shaped copy

- bounded batches, each under the time budget, throttled, resumable after a kill, idempotent on re-run
- rows written by new code during the backfill; NULL, malformed and boundary rows; replica lag under budget

### V14. Reversibility: round-trip

- a destructive step has a data-preserving down, or a reviewed "irreversible" marker and a backup point

### V15. Schema drift: the diff tool exits 0

- model against migrations; migrations against the live schema of each environment; ORM auto-sync off in production (`synchronize`, `db push`, `ddl-auto=update`, `sync({ alter })`, MikroORM `schema:update --run` at start)

### V20. Missing constraint: constraint rejection

- one raw write per constraint (not-null, FK, unique, check, exclusion), through each validation-skipping path above
- a parent deleted while a child is inserted

### V21. Identifier exhaustion: the sequence set near the type maximum

- `ALTER SEQUENCE … RESTART WITH 2147483640`, then insert (int4)
- every FK column that references the key has the same width; JS clients receiving ids > 2^53 get strings

### V23. Retention / unbounded growth: seeded aged rows

- the job deletes in indexed batches or drops partitions, leaves in-policy rows, and covers soft-deleted rows and log and audit tables with PII

### V24. Backup / restore: a restore drill, not a backup log

- restore the latest backup into a scratch instance; run row counts and checksums; record the time (RTO) and the newest recovered commit (RPO); PITR to a timestamp; the key of an encrypted backup is at hand
