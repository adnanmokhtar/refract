# Proof oracles: data, reads (N+1, indexes, unbounded reads, paging)

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Real ORM, real engine in a container: SQLite or a fake hides the race, the lock and the plan. Seed at the production growth class. Settled questions: [`../precedents/data.md`](../precedents/data.md).

## Oracles

- **Query-count scaling** (V1): the count at N = 2 equals the count at N = 20
- **Plan shape** (V2, V3, V4): `EXPLAIN` on production-shaped, `ANALYZE`d data uses the intended access path

## Query-count scaling

Seed 2, clear the identity map and the counter, call the endpoint; seed 18 more, clear, call again; the two counts are equal.
**Fails first when** the second is the first plus 18 × (queries per row).

What makes the test pass falsely:
- a page size under 20 hides the growth: ask for 50;
- entities still in the session after seeding hide the lazy loads: MikroORM `em.clear()`; under JUnit seed in its own transaction, never inside a test-wide `@Transactional`;
- Laravel's `expectsDatabaseQueryCount` counts from the call to the end of the test: call it after seeding.

**Bulk runtime form** (thousands of candidates): turn on the ORM's lazy-load raise and run the existing e2e suite. Each raise names
a line, and that line still gets its own count test.

| ORM | Switch | Blind spot |
|---|---|---|
| Rails | `strict_loading_by_default` | Bullet misses a finder inside a loop |
| Laravel | `Model::preventLazyLoading()` | flags only results of more than one row; with `automaticallyEagerLoadRelationships()` (12.8+) it stops flagging from 12.15 |
| SQLAlchemy | `raiseload('*')` | not applied during flush |
| Django | `django-zeal` (`nplusone` is unmaintained since 2018); from 6.1 `FETCH_RAISE` in a test-only manager's `get_queryset().fetch_mode(…)`, raising `FieldFetchBlocked` | |
| Hibernate | statistics with a per-request threshold | |

## Plan shape

Seed to the production row estimate (`generate_series`), `ANALYZE`, then plan the statement **captured from the query log, not
re-typed**, with its parameters. **Fails first when** `EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON)` shows, anywhere in the tree, a
`Seq Scan` on the large relation with high `Rows Removed by Filter`, a `Sort Method: external`, or a misestimate above 10× on the hot node.

- MySQL: `EXPLAIN ANALYZE`. MongoDB: `explain("executionStats")` fails on `totalDocsExamined` ≫ `nReturned`. SQLite: `EXPLAIN QUERY PLAN`, `SCAN` against `SEARCH … USING INDEX`.
- Before writing the migration: `SELECT * FROM hypopg_create_index('CREATE INDEX …')`, then a **plain** `EXPLAIN`. An estimate only.
- A prepared statement may switch to a generic plan after repeated runs: test that one too with `SET plan_cache_mode = force_generic_plan`.

## Counting queries per stack

**Reuse the repo's own counter first.** No hit means the counter is part of the fix:

```bash
rg -l --pcre2 'django_assert_(?:max_)?num_queries|assertNumQueries|assert_queries_count|perform_constant_number_of_queries|expectsDatabaseQueryCount|getPrepareStatementCount|SQLStatementCountValidator|\$on\(\s*["\x27]query|loggerFactory|\blogQuery\(|before_cursor_execute|QueryTracer|DbCommandInterceptor|preventLazyLoading|shouldBeStrict|strict_loading|raiseload|\bzeal(?:_context|_ignore|\.middleware)\b|nplusone|Prosopite|Bullet\.enable' -g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/dist/**' .
```

Count every statement, writes included; drop `begin`, `commit` and `savepoint` when the claim is about reads.

| Stack / ORM | Counter |
|---|---|
| **MikroORM 6** | a `DefaultLogger` subclass counting in `logQuery(ctx)` when `ctx.query` is set, wired through `loggerFactory`; it is called whether or not `debug` is on (checked on 6.6.16) |
| **Prisma** | `log: [{ emit: 'event', level: 'query' }]` and `$on('query')`, not `$extends`, which counts operations and not SQL |
| **TypeORM** | a `Logger` counting in `logQuery()`, with `logging: ['query']` |
| **Sequelize · Drizzle · Knex · Mongoose** | `logging` · `logger: { logQuery }` · `knex.on('query')` · `mongoose.set('debug', fn)` |
| **Django** | `django_assert_num_queries(n)` (pytest) or `assertNumQueries(n)`; savepoints of a nested `atomic()` are counted |
| **SQLAlchemy 2** | `before_cursor_execute`; for an `AsyncEngine` listen on `engine.sync_engine` |
| **Rails** | 7.2 or later: `assert_queries_count(n)` (skips SCHEMA and query-cache hits). Before, or RSpec: `n_plus_one_control`, or count `sql.active_record` notifications minus `payload[:name] == "SCHEMA"` and `payload[:cached]` |
| **Laravel** | `$this->expectsDatabaseQueryCount($n)` (9.51 or later) or `DB::listen` |
| **Hibernate / Spring** | `hibernate.generate_statistics=true`, `Statistics.clear()`, `getPrepareStatementCount()` (lazy loads included); or `SQLStatementCountValidator` over datasource-proxy |
| **Go** | GORM: callbacks after the query **and** the create, update, delete, row and raw processors. pgx v5: a `QueryTracer` on `ConnConfig.Tracer` |
| **EF Core** | a `DbCommandInterceptor` overriding the three `…Executing` methods **and their `…Async` twins**: async queries call only those |
| **Ecto** | `:telemetry` on `[:my_app, :repo, :query]` |

## Class variants

### V1. N+1 / lazy loading: query-count scaling

- a second-level relation (order → items → product); a relation read by a serializer, DTO getter, `toJSON` or template, not the controller
- a count or existence per row (Rails `.count` against `.size`, `exists?` in a loop); per-row authorization loading the owner
- access behind a flag or role: run the test with it on
- a GraphQL field resolver per parent; the CSV export and the background job over the same set
- a polymorphic, `has_many :through` or soft-delete-scoped relation; writes in a loop
- page 2 of the same list: some paginators take another path

### V2. Missing index / non-sargable predicate: plan shape on production-shaped data

- every filter combination the endpoint accepts; every sort column and direction, `NULLS FIRST/LAST` included
- the first page and a deep one; an `IN` list of 1 and of hundreds
- `lower(col) = …` needs an expression index or `citext`; prefix against infix `LIKE`
- a parameter whose type differs from the column's: the implicit cast disables the index
- generic against custom plan; most common against rare value; largest against smallest tenant
- a partial index whose predicate (`deleted_at IS NULL`) the query must repeat

### V3. Unbounded read: seed cap + 1 rows; the response holds ≤ cap and the SQL carried a `LIMIT`

- no `limit`; `limit=0`, `-1`, `1e9`, `abc`; GraphQL `first:`; an empty search term that matches everything
- export, report, admin and background-job paths; a nested collection inside one item (an order with 10k lines)

### V4. Pagination correctness: walk every page while inserting and deleting; no duplicates, no gaps

- ties in the sort key with no unique tiebreaker; NULLs in the sort key; descending order
- a tampered cursor; a cursor pointing at a deleted row; the last page
