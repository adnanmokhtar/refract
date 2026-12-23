# Proof oracles: data, schema and migrations (locks, compatibility, rollback, constraints, retention)

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Run it on the real ORM against the real database engine, in a container. SQLite or an in-memory fake hides the race, the lock and the plan. Seed rows at the production growth class, not three. Settled questions: [`../precedents/data.md`](../precedents/data.md).

## Oracles

- **Constraint rejection** (V6, V20, V21): A raw write as the app role is rejected with the constraint's SQLSTATE
- **Round-trip** (V13, V14, V15): `up → down → up` leaves a zero schema diff and the data intact
- **Value vectors** (V18, V19, V21): Fixed and property-based vectors on money, time and id boundaries give the specified result

## Constraint rejection

**Fails first when:** a raw write that skips the ORM's validation **succeeds**. Expected SQLSTATEs:
`23502` not-null, `23503` FK, `23505` unique, `23514` check, `23P01` exclusion.

| Stack | Shape |
|---|---|
| Jest/Vitest | `await expect(orm.em.getConnection().execute('INSERT INTO sellers (slug) VALUES (?), (?)', ['a', 'a'])).rejects.toThrow(UniqueConstraintViolationException)` (MikroORM also maps FK, not-null and check violations); node-postgres errors carry `.code === '23505'` |
| pytest | `with pytest.raises(IntegrityError): Seller.objects.bulk_create([Seller(slug="a"), Seller(slug="a")])` (bulk paths skip model validation) |
| Go | `var pgErr *pgconn.PgError; if !errors.As(err, &pgErr) \|\| pgErr.Code != "23505" { t.Fatal(err) }` |
| JUnit | `assertThrows(DataIntegrityViolationException.class, () -> jdbc.update("INSERT …"))`; the SQLSTATE is on the cause's `getSQLState()` |
| RSpec | `expect { Seller.insert_all([{ slug: "a" }, { slug: "a" }]) }.to raise_error(ActiveRecord::RecordNotUnique)` |
| PHPUnit | `DB::table('sellers')->insert([...])` inside `try`; assert `QueryException` with `$e->errorInfo[0] === '23505'` |

Paths that skip validation are the variants (V20): `update_all`, `QuerySet.update()`, `insertMany`,
bulk import, raw SQL.

## Lock budget

**Fails first when:** a long reader holds `ACCESS SHARE`, the migration queues for its
`ACCESS EXCLUSIVE`, and an ordinary `SELECT` queues behind the migration past the budget.

```text
session A  BEGIN; SELECT 1 FROM orders LIMIT 1;          -- a long reader; hold it open
session B  run the migration under test through the project's runner, with production settings
session C  SET statement_timeout = '<budget>'; SELECT count(*) FROM orders;   -- must succeed
pass:      B fails fast with 55P03 (lock_not_available) under its lock_timeout and C succeeds
fail:      B waits, C times out behind it (57014): the lock queue, not the DDL, took the table
```

Runner entry points for session B: MikroORM `orm.migrator.up()` (`getMigrator()` is gone in v7), TypeORM
`dataSource.runMigrations()`, Knex `knex.migrate.latest()`, Django `call_command("migrate")`,
Alembic `command.upgrade(cfg, "head")`, `bin/rails db:migrate`, `Artisan::call('migrate')`,
golang-migrate `m.Up()`, Flyway `migrate()`. Statically, `eugene trace` (MIT) runs a script in a
transaction and reports the locks each statement takes, and squawk names the rule. A table rewrite
needs the timed rehearsal on a restored copy: `migration-rehearsal` (database pack).

## Compatibility (N-1)

**Fails first when:** the previous release's suite fails against the migrated schema: a renamed or
dropped column still selected, a `NOT NULL` the old inserts omit, a removed enum value.

```bash
git worktree add ../prev "$(git describe --tags --abbrev=0)"
# migrate the test database with the NEW migrations, then run the OLD suite against it
(cd ../prev && DATABASE_URL="$TEST_DATABASE_URL" npm test)     # pytest · go test ./... · mvn test · bundle exec rspec · php artisan test
```

The reverse order (new code against the old schema, before migrating) is the code-first variant.

## Round-trip

**Fails first when:** `up → down → up` leaves a schema diff, or the down step loses data it claims
to keep.

```bash
pg_dump --schema-only --no-owner "$TEST_DATABASE_URL" > before.sql
# one step down, then up again, with the project's runner
pg_dump --schema-only --no-owner "$TEST_DATABASE_URL" > after.sql
diff -u before.sql after.sql          # must be empty; also compare row counts or checksums of the touched tables
```

Runner steps: MikroORM `migration:down` / `migration:up` (and `migration:check` for model drift);
Django `migrate <app> <previous>` / `migrate <app>` (and `makemigrations --check --dry-run`); Rails
`bin/rails db:migrate:redo`; Laravel `migrate:rollback --step=1` then `migrate`; Alembic
`downgrade -1` / `upgrade head`; Prisma `migrate diff … --exit-code` for drift. A runner with no down
step makes the class forward-only by policy (`precedents/data.md § 16`) and this oracle `N/A`.

## Class variants

### V11. Blocking DDL: lock budget under load

- **Proof**: Under concurrent load no statement waits on the migration longer than the budget
- each statement of the migration separately (one safe statement does not clear the file)
- production-scale rows (an empty dev table hides rewrites)
- a long reader holding `ACCESS SHARE` when the DDL arrives: with `lock_timeout` the migration must fail fast
- `CREATE INDEX CONCURRENTLY` interrupted → an `INVALID` index; the re-run must drop and recreate it
- MySQL: an open transaction holding the metadata lock; `ALGORITHM=INSTANT` / `INPLACE, LOCK=NONE` spelled out so an unsupported change errors instead of copying

### V12. Backward-incompatible schema change: compatibility (N-1)

- **Proof**: The previous release's suite passes against the new schema
- rename or drop a column or table (ORM schema caches and explicit column lists still name it)
- `NOT NULL` added while old code inserts without the column; a changed default (Rails omits default-valued columns from `INSERT`)
- an enum value removed or renamed; a narrowed type; a new FK or CHECK that rows written by old code violate
- code-first order: new code against the old schema

### V13. Backfill / data migration: run on a production-shaped copy

- bounded batches, each under the time budget, throttled, resumable after a kill, idempotent on re-run
- rows written concurrently by new code during the backfill; NULL, malformed and boundary rows; replica lag under budget

### V14. Reversibility: round-trip

- a destructive step has a data-preserving down, or an explicit reviewed "irreversible" marker and a backup point

### V15. Schema drift: the diff tool exits 0

- model vs migrations; migrations vs the live schema per environment; ORM auto-sync off in production (`synchronize`, `db push`, `ddl-auto=update`, `sync({ alter })`, MikroORM `schema:update --run` at start)

### V20. Missing constraint: constraint rejection

- one raw write per constraint (not-null, FK, unique, check, exclusion)
- paths that skip ORM validation: `update_all`, `QuerySet.update()`, `insertMany`, bulk import, raw SQL
- a parent deleted concurrently while a child is inserted

### V21. Identifier exhaustion: the sequence set near the type maximum

- `ALTER SEQUENCE … RESTART WITH 2147483640`, then insert (int4)
- every FK column referencing the key has the same width; JS clients receiving ids > 2^53 get strings

### V23. Retention / unbounded growth: seeded aged rows

- the retention job deletes in indexed batches (or drops partitions), leaves in-policy rows, and covers soft-deleted rows and log / audit tables with PII

### V24. Backup / restore: a restore drill, not a backup log

- restore the latest backup into a scratch instance, run row-count and checksum queries, record the time (RTO) and the newest recovered commit (RPO); PITR to a timestamp; the key for encrypted backups is available
