# Proof oracles: performance, memory, buffering and growth

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

A count that does not move between runs proves the defect **exists**; timing only shows what it **costs** ([`timing.md`](timing.md)). Mock a slow downstream at its network edge, never the code under test. Settled questions: [`../precedents/performance.md`](../precedents/performance.md).

## Oracles

- **Heap growth** (V29, V32): retained memory stays flat across batches of distinct inputs after a forced GC
- **Socket / handle count** (V30, V32): connections opened, handles and pool slots return to baseline across N calls

## Heap growth

**Fails first when:** retained memory grows with each batch of **distinct** inputs (the same key repeated hides a per-key leak).
Prefer a structural count when one exists (the cache map's size, listeners, active timers): it is exact and needs no noise band.

Node, with `--expose-gc`: 200 warm-up calls, then two batches of 2,000 distinct inputs; read `heapUsed` after `gc()` at the three
points a, b, c. Assert `c − b` under a floor: a leak shows c − b ≈ b − a, both large; warm-up alone shows only in b − a.

- Go: `runtime.GC()` then `HeapAlloc`; `runtime.NumGoroutine()` back to baseline; `goleak.VerifyNone(t)`. Python: `tracemalloc` snapshots after `gc.collect()`. Ruby: `GC.start`, then `ObjectSpace.each_object(Klass).count`.
- JVM: raw heap numbers are too noisy to assert: a structural count, or a `WeakReference` that must clear after `System.gc()` in a bounded loop.
- PHP-FPM memory resets each request: assert only in long-running workers (queue workers, Octane).

What the test cannot isolate goes to `memory-growth-scan` (performance pack), `references/live-hunt.md`, for a soak.

## Socket and handle count

**Fails first when:** N calls open N connections (a client or agent built per call), or handles and pool slots do not return to
baseline, the error path included. Count on the **server** side of a local stub, after 50 calls: Node `'connection'` events, Go
`ConnState` with `http.StateNew`, a Python `asyncio.start_server` callback; the count is ≤ the pool size.

Handles and pool slots: Jest `--detectOpenHandles`; `goleak`; Python `-W error::ResourceWarning`; node-postgres `pool.totalCount` /
`idleCount` / `waitingCount`, HikariCP's pool MXBean, SQLAlchemy `engine.pool.checkedout()`.

## Time ratio at N vs 10N

**Fails first when:** the work at 10N costs about 100× the work at N (quadratic) on an input the request or the data sizes. Count
operations where you can: a counter in the comparator or the inner lookup gives N × M before and N + M after, with no clock.
Otherwise the median of 5 runs per size after a warm-up, at 1,000 and 10,000, and the ratio under 30: linear is ≈ 10 per decade,
quadratic ≈ 100 (§ Noise band rules for timing oracles, rule 2). Take the sizes from production (the largest page, import or
tenant), not from the fixture.

## Class variants

### V29. Full buffering of large payloads: heap growth (RSS high-water)

- a payload 10× the typical size; the export route building a whole array; a slow consumer (backpressure ignored); a body or stream never consumed

### V30. Client, agent or pool built per call: socket count

- N sequential and N concurrent calls; a client built in `catch` or on the retry path; a pool per tenant built per request

### V31. Compile, construct or format per call: allocations per operation, else the timing protocol

- regex, schema validator, template, serializer or formatter config built per call; the cold first call against the warm one

### V32. Memory growth: heap growth / structural count

- N **distinct** keys, not one key repeated; a module-level map keyed by id; memoisation on unbounded arguments
- a listener per request; an interval never cleared; a closure capturing the request; a `ThreadLocal` in a pool; a leaked goroutine; a promise chain that never settles
- a worker loop over batches with one unit of work (no `clear()` / `fork()`)

### V33. Cache correctness: cross-tenant denial / write-then-read / call count

- the key across tenant A and B, user, role or permission, locale and currency; `public` caching on an authenticated response; a missing `Vary`
- no TTL; a TTL with no size bound; identical TTLs on keys written together; invalidation on every write path (update, delete, bulk, admin, import)
- K concurrent misses on a hot key → exactly 1 origin call; hot-key expiry; the cache down → the request still served within budget

### V35. Accidental complexity: time ratio at N vs 10N

- **Proof**: work on request- or data-sized input grows about 10× per decade, not about 100×
- `includes` / `indexOf` / `find`, `remove` / `pop(0)`, a sort, string `+=` or a repeated `filter().length` inside a loop; nested loops over two inputs
- owned by the algorithms pack when it is installed
