# Proof oracles: performance, memory, buffering and growth

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

A count that does not move between runs proves the defect **exists**; timing only shows what it **costs**. For a cost claim read [`timing.md`](timing.md). Mock a slow downstream at its network edge, never the code under test. Settled questions: [`../precedents/performance.md`](../precedents/performance.md).

## Oracles

- **Heap growth** (V29, V32): Retained memory stays flat across batches of distinct inputs after a forced GC
- **Socket / handle count** (V30, V32): Connections opened, handles and pool slots return to baseline across N calls

## Heap growth

**Fails first when:** retained memory grows with each batch of **distinct** inputs (the same key
repeated hides a per-key leak). Prefer a structural count when one exists: the cache map's size,
the listener count, the active timer count: it is exact and needs no noise band.

```ts
// run the worker with --expose-gc (e.g. node --expose-gc node_modules/.bin/jest --runInBand)
const retained = () => { global.gc!(); return process.memoryUsage().heapUsed; };
for (let i = 0; i < 200; i++) await hit(i);                 // warm-up
const a = retained(); for (let i = 200; i < 2200; i++) await hit(i);
const b = retained(); for (let i = 2200; i < 4200; i++) await hit(i);
const c = retained();
expect(c - b).toBeLessThan(EPSILON_BYTES);                  // a leak shows c − b ≈ b − a, both large
```

| Stack | Same shape |
|---|---|
| pytest | `tracemalloc.start()`; `gc.collect()`; snapshots between batches; `sum(s.size_diff for s in s2.compare_to(s1, "filename"))` |
| Go | `runtime.GC(); runtime.ReadMemStats(&m)` → `m.HeapAlloc` between batches; `runtime.NumGoroutine()` back to baseline; `goleak.VerifyNone(t)` |
| JUnit | a structural count through a test hook, or a `WeakReference` to a per-request object that must clear after `System.gc()` in a bounded loop; raw heap numbers on the JVM are too noisy to assert |
| RSpec | `GC.start; ObjectSpace.each_object(Klass).count` between batches |
| PHPUnit | per-request PHP-FPM memory resets each request; assert `memory_get_usage()` across N jobs only in long-running workers (queue workers, Octane) |

Anything the test cannot isolate goes to `memory-growth-scan` (performance pack), `references/live-hunt.md`, for a soak.

## Socket and handle count

**Fails first when:** N calls open N connections (a client or agent built per call), or handles and
pool slots do not return to baseline.

```ts
let opened = 0;
const stub = http.createServer((_, res) => res.end('ok')).on('connection', () => opened++);
await new Promise<void>(r => stub.listen(0, r));
const url = `http://127.0.0.1:${(stub.address() as AddressInfo).port}`;
for (let i = 0; i < 50; i++) await client.fetchQuote(url);
expect(opened).toBeLessThanOrEqual(POOL_SIZE);   // before the fix: 50
```

Go: `srv := httptest.NewUnstartedServer(h); srv.Config.ConnState = func(_ net.Conn, s http.ConnState) { if s == http.StateNew { atomic.AddInt64(&opened, 1) } }; srv.Start()`.
Python: count connections in an `asyncio.start_server` callback. Handles and pool slots: Jest
`--detectOpenHandles`; `goleak`; Python `-W error::ResourceWarning`; node-postgres `pool.totalCount`
/ `idleCount` / `waitingCount`, HikariCP's pool MXBean, SQLAlchemy `engine.pool.checkedout()`
back to baseline after N iterations, including the error path.

## Time ratio at N vs 10N

**Fails first when:** the work at 10N costs about 100× the work at N (quadratic) on an input the
request or the data sizes. Count operations where you can: a counter in the comparator or the
inner lookup gives N × M before the fix and N + M after, with no clock. Otherwise time each size
the median of 5 runs after a warm-up, and separate pass from fail by a factor, not a percentage
(§ Noise band rules for timing oracles, rule 2).

```ts
const time = (n: number) => { const { orders, ids } = seed(n); const t0 = performance.now(); reconcile(orders, ids); return performance.now() - t0; };
const median = (n: number) => { const xs = Array.from({ length: 5 }, () => time(n)).sort((a, b) => a - b); return xs[2]; };
time(1_000);                                             // warm-up
expect(median(10_000) / median(1_000)).toBeLessThan(30); // linear ≈ 10 per decade; before the fix (includes in a loop) ≈ 100
```

Python: `min(timeit.repeat(lambda: f(data(n)), number=1, repeat=5))` at n and 10n. Go: a benchmark
per size (`b.Run(fmt.Sprint(n), …)`) and the ratio of ns/op. JMH: `@Param` over the sizes. Take
the sizes from production (the largest page, import or tenant), not from the fixture.

## Class variants

### V29. Full buffering of large payloads: heap growth (RSS high-water)

- a payload 10× the typical size; the export route building a whole array; a slow consumer (backpressure ignored); a body or stream never consumed

### V30. Client, agent or pool built per call: socket count

- N sequential and N concurrent calls; the error path (a client built in `catch`); a retry path; a pool per tenant built per request

### V31. Compile, construct or format per call: allocations per operation, else the timing protocol

- regex, schema validator, template, serializer or formatter config built per call; the cold first call vs warm

### V32. Memory growth: heap growth / structural count

- N **distinct** keys, not one key repeated; a module-level map keyed by id; memoisation on unbounded arguments
- a listener per request; an interval never cleared; a closure capturing the request; a `ThreadLocal` in a pool; a leaked goroutine; a promise chain that never settles
- a worker loop over batches with one unit of work (no `clear()` / `fork()`)

### V33. Cache correctness: cross-tenant denial / write-then-read / call count

- the key across tenant A and B, user, role or permission, locale and currency; `public` caching on an authenticated response; a missing `Vary`
- no TTL; a TTL with no size bound; identical TTLs on keys written together; invalidation on every write path (update, delete, bulk, admin, import)
- K concurrent misses on a hot key → exactly 1 origin call; hot-key expiry; the cache down → the request still served within budget

### V35. Accidental complexity: time ratio at N vs 10N

- **Proof**: Work on request- or data-sized input grows about 10× per decade, not about 100×
- `includes` / `indexOf` / `find` inside a loop; nested loops over two inputs; `remove` / `pop(0)` in a loop; a sort inside a loop; string `+=` in a loop; a repeated `filter().length`
- the ratio is about 10× per decade after the fix and about 100× before (quadratic); owned by the algorithms pack when it is installed
