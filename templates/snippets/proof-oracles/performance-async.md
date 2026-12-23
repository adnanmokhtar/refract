# Proof oracles: performance, calls that wait or block

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

A count that does not move between runs proves the defect **exists**; timing only shows what it **costs**. For a cost claim read [`timing.md`](timing.md). Mock a slow downstream at its network edge, never the code under test. Settled questions: [`../precedents/performance.md`](../precedents/performance.md).

## Oracles

- **Max in-flight** (V25, V26): The peak number of concurrent calls is ≥ 2 where they should overlap, and ≤ the cap where they must be bounded
- **Timeout firing** (V22, V34): A dependency that never answers is abandoned within timeout + margin

## Wall-clock with mocked latency

**Fails first when:** three independent dependencies mocked at L = 100 ms take ≈ 3L together.

```ts
const L = 100;
const after = <T>(v: T) => () => new Promise<T>(r => setTimeout(() => r(v), L));
jest.spyOn(inventory, 'get').mockImplementation(after(stock));
jest.spyOn(pricing, 'quote').mockImplementation(after(price));
jest.spyOn(reviews, 'list').mockImplementation(after([]));
const t0 = performance.now(); await service.orderDetail(id);
expect(performance.now() - t0).toBeLessThan(2 * L);   // before the fix ≈ 3L
```

The deterministic form needs no clock: with fake timers, start the call, advance by L, and assert it
settled: `let done = false; p.then(() => (done = true)); await vi.advanceTimersByTimeAsync(L); expect(done).toBe(true)`.

| Stack | Same shape |
|---|---|
| pytest (asyncio) | `AsyncMock(side_effect=lambda *a, **k: asyncio.sleep(L, result=v))` per dependency; `time.perf_counter()` around the call; assert `< 2 * L` |
| Go | fakes that `time.Sleep(L)`; `start := time.Now(); svc.Detail(ctx, id); if time.Since(start) >= 2*L { t.Fatal(…) }` |
| JUnit | `doAnswer(inv -> { Thread.sleep(L); return v; }).when(dep).call(any())`; `System.nanoTime()` around the call |
| RSpec | `allow(dep).to receive(:call) { sleep(L); v }`; `Process.clock_gettime(Process::CLOCK_MONOTONIC)` around the call |
| PHPUnit | only where the code issues concurrent requests (`Http::pool`, Guzzle promises): a local stub that sleeps L per endpoint |

## Max in-flight

**Fails first when:** the peak is 1000 for a 1000-item fan-out that must be capped, or 1 for calls
that should overlap.

```ts
let inFlight = 0, peak = 0;
jest.spyOn(shipping, 'quote').mockImplementation(async () => {
  peak = Math.max(peak, ++inFlight); await new Promise(r => setTimeout(r, 5)); inFlight--; return 1;
});
await service.quoteCart(cartWithItems(1000));
expect(peak).toBeLessThanOrEqual(8);   // the limiter's cap; before the fix: 1000
```

Python: the same counter inside the `AsyncMock`. Go: `atomic.AddInt64` with a compare-and-swap
peak. Java: `AtomicInteger`. Ruby: a `Mutex`-guarded counter. Add the concurrent-requests variant:
two requests each fanning out must still respect a **global** cap when the limit is meant to protect
the downstream.

## Event-loop delay

**Fails first when:** synchronous work on the request path (a `…Sync` call, `bcrypt.hashSync`, a
large `JSON.parse`) pushes the p99 loop delay past the budget under concurrent requests.

```ts
import { monitorEventLoopDelay } from 'node:perf_hooks';
const h = monitorEventLoopDelay({ resolution: 10 }); h.enable();
await Promise.all(Array.from({ length: 20 }, () => app.inject({ method: 'POST', url: '/signup', payload })));
h.disable();
expect(h.percentile(99) / 1e6).toBeLessThan(BUDGET_MS);   // the histogram records nanoseconds
```

Measure the benign control (an endpoint with no such work) the same way first; the budget is a
margin over that baseline, not an absolute number. Python asyncio: run with `loop.set_debug(True)`
and `loop.slow_callback_duration = 0.05`, and assert the `asyncio` logger emitted no slow-callback
warning. Reactor / WebFlux: `BlockHound.install()` makes a blocking call on a non-blocking thread
throw. Thread-per-request servers have no loop to stall (`precedents/performance.md § 27`): measure
worker-seconds instead.

## Timeout firing

**Fails first when:** a dependency that never answers holds the caller past timeout + margin, or a
statement past the database's timeout is not cancelled.

- **Database:** lower the timeout through the **same configuration path production uses** (the env var or role setting), then run `SELECT pg_sleep(<timeout + 1 s>)` through the app's own pool and expect SQLSTATE `57014`; assert the production value separately with `SHOW statement_timeout` on a pooled connection. A lock wait past `lock_timeout` raises `55P03`.
- **Outbound HTTP:** a real socket that accepts and never answers: Node `http.createServer(() => {})`, Go `httptest.NewServer` whose handler waits on `r.Context().Done()`, a Python `asyncio.start_server` that never writes. Assert the call rejects with the client's timeout error within timeout + margin. A mock that *raises* a timeout error proves the handler of the error, not that the timeout is configured.

## Class variants

### V25. Sequential awaits of independent I/O: wall-clock with mocked latency / max in-flight

- **Proof**: Independent calls each mocked at latency L finish in < 2L, not ≈ k × L
- two calls and three or more; calls inside a branch taken only for some inputs
- one dependency failing: the error path must not serialise the others (`Promise.all` vs `allSettled` semantics kept as designed)
- "async, so concurrent": `await` in sequence inside an `async` function; `for … of` with `await` over independent items
- a dependent pair as the control (cursor pagination, a rate-limited or ordered downstream): it must stay sequential

### V26. Unbounded fan-out: max in-flight

- `map` + `Promise.all`; `for` + `push` + `allSettled`; `asyncio.gather(*…)`; `create_task` in a loop; a goroutine per item; `parallelStream`; a `CompletableFuture` per item; `Task.WhenAll(Select)`; `Parallel.ForEach` without a max degree; a consumer with unbounded prefetch
- 1,000 items; 0 and 1 item; nested fan-out (each item fans out again)
- retries multiplying the in-flight count; two concurrent requests against a global cap

### V27. Network N+1: call-count scaling

- per-item `fetch` or SDK call (payments, storage, LLM) where a batch API exists; per-item cache `GET` where `MGET` or a pipeline exists
- a per-field resolver calling a service; webhook fan-out per row; a cache-miss loop
- the same at N = 2 and N = 20; a partial cache hit (some keys cached, some not)

### V28. Blocking work on the event loop or async runtime: event-loop delay

- **Proof**: The p99 event-loop delay under concurrent requests stays under the stated budget
- Node: `fs.*Sync`, `crypto.pbkdf2Sync` / `scryptSync` / `generateKeyPairSync`, `zlib.*Sync`, `child_process.*Sync`, sync `bcrypt`, large `JSON.parse` / `stringify` or a deep-clone idiom, a big `sort`, a template compiled per request, a catastrophic regex
- Python async: `requests` / `urllib`, `time.sleep`, a sync DB driver or ORM call, file I/O, `subprocess`, boto3, a sync Redis client, `asyncio.to_thread` with no limiter
- JVM and .NET: `.block()` or JDBC on a Netty / WebFlux thread; `.Result`, `.Wait()` or `Thread.Sleep` in a handler; `async void`
- the largest realistic payload; K concurrent requests; the first (cold) call vs warm; the cost parameter turned up (hash rounds, compression level)

### V34. Outbound timeout: timeout firing

- connect, TLS handshake, DNS, response headers; idle between chunks (a slow drip) vs a **total** deadline including the body
- pool acquire; a retry loop's total budget; a Redis command; a queue handler's deadline
- retries multiplying the total time past the caller's own budget
- each fails within deadline + margin, and sockets, handles and pool slots return to baseline
