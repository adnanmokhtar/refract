# Proof oracles: data, reads (N+1, indexes, unbounded reads, paging)

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Run it on the real ORM against the real database engine, in a container. SQLite or an in-memory fake hides the race, the lock and the plan. Seed rows at the production growth class, not three. Settled questions: [`../precedents/data.md`](../precedents/data.md).

## Oracles

- **Query-count scaling** (V1, V3 (writes in a loop)): The count at N = 2 equals the count at N = 20
- **Plan shape** (V2, V3, V4): `EXPLAIN` on production-shaped, `ANALYZE`d data uses the intended access path

## Query-count scaling

**Fails first when:** the count at N = 20 is the count at N = 2 plus 18 × (queries per row).
Ask for a page size that holds all 20 rows, or pagination hides the growth.

```ts
// Jest/Vitest: NestJS on Fastify + MikroORM (sql[] from the CountingLogger below)
it('lists orders in a constant number of queries', async () => {
  await seedOrders(2);  orm.em.clear(); sql.length = 0;
  await app.inject({ method: 'GET', url: '/orders?limit=50' }); const small = sql.length;
  await seedOrders(18); orm.em.clear(); sql.length = 0;
  await app.inject({ method: 'GET', url: '/orders?limit=50' }); const large = sql.length;
  expect(large).toBe(small);   // before the fix: small + 18 × (queries per order)
});
```

| Stack | Same shape |
|---|---|
| pytest + Django | seed 20 rows, then `with django_assert_num_queries(small): client.get("/api/orders/?page_size=50")`, where `small` is the count measured at 2 rows |
| Go | `seed(2); small := count(func() { get("/orders?limit=50") }); seed(18); large := count(…); if large != small { t.Fatalf("queries grew with rows: %d → %d", small, large) }` |
| JUnit + Hibernate | `seed(2); stats.clear(); mvc.perform(get("/orders?size=50")); long small = stats.getPrepareStatementCount();`: again at 20, `assertEquals(small, large)`. Seed in its own transaction and `em.clear()`; a test-wide `@Transactional` keeps seeded entities in the persistence context and hides the lazy loads |
| RSpec | `create_list(:order, 2); small = sql_count { get orders_path(per_page: 50) }`: again at 20, `expect(large).to eq(small)`; Minitest ≥ 7.2: `assert_queries_count(small) { get orders_path(per_page: 50) }` |
| PHPUnit (Laravel) | `Order::factory()->count(20)->create(); $this->expectsDatabaseQueryCount($small); $this->getJson('/api/orders?per_page=50')->assertOk();` |

**Bulk runtime form** (thousands of candidates): switch on the ORM's lazy-load-raise mode and run the
existing e2e suite: Rails `strict_loading_by_default`, Laravel `Model::preventLazyLoading()`,
SQLAlchemy `raiseload('*')`, Django `django-zeal` (`nplusone` is unmaintained since 2018) or, from
6.1, `FETCH_RAISE` set in a test-only manager's `get_queryset().fetch_mode(…)` (raises
`FieldFetchBlocked`; Django 6.1 docs, *Fetch modes*), Hibernate
statistics with a per-request threshold. A raise names the line; each one still gets its constancy
test. Blind spots: Laravel flags lazy loading only on results of more than one row, and with
`automaticallyEagerLoadRelationships()` on (12.8+) it stops flagging at all from 12.15; SQLAlchemy's
raiseload does not apply during flush; Bullet misses a finder inside a loop. There, only a count proves it.

## Plan shape

**Fails first when:** the plan for the statement the ORM emits (captured from the query log, not
re-typed) shows a `Seq Scan` on a large relation with high `Rows Removed by Filter`, a
`Sort Method: external`, or a misestimate above 10× on the hot node.

```ts
// seed to the production row estimate, then ANALYZE, then plan the captured SQL
await conn.execute(`INSERT INTO orders (customer_id, created_at)
  SELECT (random() * 50000)::int, now() - random() * interval '365 days' FROM generate_series(1, 2000000)`);
await conn.execute('ANALYZE orders');
const [{ 'QUERY PLAN': [{ Plan }] }] = await conn.execute(`EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON) ${capturedSql}`, params);
const nodes = (n: any): any[] => [n, ...(n.Plans ?? []).flatMap(nodes)];
expect(nodes(Plan).find(n => n['Node Type'] === 'Seq Scan' && n['Relation Name'] === 'orders')).toBeUndefined();
```

| Stack | Same shape |
|---|---|
| pytest | `cursor.execute("EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON) " + sql, params)`; Django `queryset.explain(format="json", analyze=True)` on Postgres |
| Go | `db.QueryRow(ctx, "EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON) "+sql, args...).Scan(&raw)`, walk `Plans` |
| JUnit | `jdbcTemplate.queryForObject("EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON) " + sql, String.class, args)` |
| RSpec | `ActiveRecord::Base.connection.select_value("EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON) #{relation.to_sql}")` |
| PHPUnit | `DB::select('EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON) '.$q->toSql(), $q->getBindings())` |
| MySQL · MongoDB · SQLite | `EXPLAIN FORMAT=JSON` / `EXPLAIN ANALYZE` · `explain("executionStats")` (`totalDocsExamined` ≫ `nReturned` fails) · `EXPLAIN QUERY PLAN` (`SCAN` vs `SEARCH … USING INDEX`) |

Before any migration, `SELECT * FROM hypopg_create_index('CREATE INDEX ON orders (customer_id, created_at)')`
then a plain `EXPLAIN` turns the before/after into a pure plan test: an estimate only. Prepared
statements switch to a generic plan after repeated executions; test that plan too with
`SET plan_cache_mode = force_generic_plan`.

## Counting queries per stack

**Reuse the repo's own counter first.** Zero hits means the counter is part of the fix:

```bash
rg -l --pcre2 'django_assert_(?:max_)?num_queries|assertNumQueries|assert_queries_count|perform_constant_number_of_queries|expectsDatabaseQueryCount|getPrepareStatementCount|SQLStatementCountValidator|\$on\(\s*["\x27]query|loggerFactory|\blogQuery\(|before_cursor_execute|QueryTracer|DbCommandInterceptor|preventLazyLoading|shouldBeStrict|strict_loading|raiseload|\bzeal(?:_context|_ignore|\.middleware)\b|nplusone|Prosopite|Bullet\.enable' -g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/dist/**' .
```

Every query-count oracle shares this harness. Count every statement the entry point sends, writes
included; drop `begin` / `commit` / `savepoint` lines when the claim is about reads.

| Stack / ORM | Counter |
|---|---|
| **MikroORM 6** | `class CountingLogger extends DefaultLogger { override logQuery(ctx: LogContext) { if (ctx.query) sql.push(ctx.query); super.logQuery(ctx); } }`, wired with `loggerFactory: (o: LoggerOptions) => new CountingLogger(o)` in the test config. The connection hands every executed statement to `logQuery` whether or not `debug` is on (checked against 6.6.16) |
| **Prisma** | `new PrismaClient({ ...options, log: [{ emit: 'event', level: 'query' }] })`, then `prisma.$on('query', () => { n++; })`: count SQL there, not `$extends` operations |
| **TypeORM** | a `Logger` whose `logQuery()` increments (the other five methods empty), passed as `logger: counter` with `logging: ['query']` |
| **Sequelize · Drizzle · Knex · Mongoose** | `logging: () => { n++; }` · `drizzle(client, { logger: { logQuery: () => { n++; } } })` · `knex.on('query', () => { n++; })` · `mongoose.set('debug', () => { n++; })` |
| **Django** | pytest-django `django_assert_num_queries(n)` / `django_assert_max_num_queries(n)` (each yields `captured.captured_queries`); `TestCase.assertNumQueries(n)` as a context manager. Savepoints from nested `atomic()` are counted |
| **SQLAlchemy 2** | `event.listen(engine, "before_cursor_execute", lambda *a: calls.append(1))`: for an `AsyncEngine`, listen on `engine.sync_engine` |
| **Rails** | ≥ 7.2 (2024-08-09): `assert_queries_count(n) { … }` (`ActiveRecord::Assertions::QueryAssertions`; skips SCHEMA queries and query-cache hits). RSpec: the `n_plus_one_control` gem's `expect { … }.to perform_constant_number_of_queries` with a `populate { \|n\| create_list(:order, n) }` block, or count `sql.active_record` notifications (below) |
| **Laravel** | `$this->expectsDatabaseQueryCount($n)` (since 9.51.0) counts from the call to the end of the test, so call it **after** seeding; or `DB::listen(fn () => $n++)` |
| **Hibernate / Spring** | `hibernate.generate_statistics=true`; `Statistics s = emf.unwrap(SessionFactory.class).getStatistics(); s.clear(); …; s.getPrepareStatementCount()` (every statement acquired, lazy loads included); or hypersistence-utils `SQLStatementCountValidator.assertSelectCount(n)` over datasource-proxy |
| **Go** | GORM: register a callback after `gorm:query` (and the create, update, delete, row and raw processors). pgx v5: a `QueryTracer` on `ConnConfig.Tracer` whose `TraceQueryStart` increments |
| **EF Core** | a `DbCommandInterceptor` overriding `ReaderExecuting`, `NonQueryExecuting`, `ScalarExecuting` **and their `…Async` twins** (async queries call only those), added with `AddInterceptors` |
| **Ecto** | `:telemetry.attach` on `[:my_app, :repo, :query]` with a counter |

```ruby
# RSpec, or Rails before 7.2: the notifications counter, skipping what assert_queries_count skips
def sql_count(&blk)
  n = 0
  counter = ->(*, payload) { n += 1 unless payload[:name] == "SCHEMA" || payload[:cached] }
  ActiveSupport::Notifications.subscribed(counter, "sql.active_record", &blk)
  n
end
```

## Class variants

### V1. N+1 / lazy loading: query-count scaling

- top-level relation on a list endpoint (orders → customer); second-level relation (order → items → product)
- relation touched by a serializer, DTO getter, `toJSON` or computed property, not by the controller
- count or existence per row (`.count` vs `.size` in Rails, `relation.count()` per item, `exists?` in a loop)
- conditional access behind a flag, feature or role (run the test with it on); per-row authorization loading the owner or membership
- GraphQL field resolver per parent; template or view iteration; CSV / export path; a background job over the same set
- polymorphic association; `has_many :through`; soft-delete-scoped relation
- writes in a loop (N `INSERT`/`UPDATE` where one bulk statement would do)
- page 2 of the same list (some paginators take a different code path)

### V2. Missing index / non-sargable predicate: plan shape on production-shaped data

- every filter combination the endpoint accepts; every allowed sort column and direction, incl. `NULLS FIRST/LAST`
- first page and a deep page; an `IN` list of 1 and of hundreds of values
- case-insensitive match (`lower(col) = …` needs an expression index or `citext`); prefix vs infix `LIKE`
- parameter type differing from the column type (implicit cast disables the index)
- generic vs custom plan (`SET plan_cache_mode = force_generic_plan`)
- most-common vs rare value; largest vs smallest tenant
- a partial index whose predicate (`deleted_at IS NULL`) the query must repeat

### V3. Unbounded read: seed cap + 1 rows; the response holds ≤ cap and the SQL carried a `LIMIT`

- no `limit`; `limit=0`, `-1`, `1e9`, `abc` (clamped, not trusted)
- export, report, admin and background-job paths; GraphQL `first:`
- a nested collection inside one item (an order with 10k lines); an empty search term that matches everything

### V4. Pagination correctness: walk every page while inserting and deleting; no duplicates, no gaps

- ties in the sort key without a unique tiebreaker; NULLs in the sort key; descending order
- a tampered cursor; a cursor pointing at a deleted row; the last page
