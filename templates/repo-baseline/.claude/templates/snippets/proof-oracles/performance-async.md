# Proof oracles: performance, calls that wait or block

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

A count that does not move between runs proves the defect **exists**; timing only shows what it **costs** ([`timing.md`](timing.md)). Mock a slow downstream at its network edge, never the code under test. Settled questions: [`../precedents/performance.md`](../precedents/performance.md).

## Oracles

- **Max in-flight** (V25, V26): the peak number of concurrent calls is ≥ 2 where they should overlap, and ≤ the cap where they must be bounded
- **Timeout firing** (V22, V34): a dependency that never answers is abandoned within timeout + margin

## Wall-clock with mocked latency

Mock each independent dependency at L = 100 ms. **Fails first when** three of them take ≈ 3L together; green is < 2L.

The deterministic form needs no clock: with fake timers start the call, advance by L (`vi.advanceTimersByTimeAsync(L)`), and assert
it settled. PHP: only where the code issues concurrent requests (`Http::pool`, Guzzle promises), against a local stub that sleeps.

## Max in-flight

A counter in the mock: up on entry, keep the peak, wait 5 ms, down. **Fails first when** the peak is 1000 for a 1000-item fan-out
that must be capped, or 1 for calls that should overlap. When the limit protects the downstream, two requests each fanning out must
still respect one **global** cap.

## Event-loop delay

**Fails first when:** synchronous work on the request path pushes the p99 loop delay past the budget under concurrent requests.

- Node: `monitorEventLoopDelay({ resolution: 10 })` around 20 parallel requests; `percentile(99)` is in **nanoseconds**.
- The budget is a margin over a benign endpoint measured the same way first, not an absolute number.
- Python asyncio: `loop.set_debug(True)`, `loop.slow_callback_duration = 0.05`, and no slow-callback warning from the `asyncio` logger.
- Reactor / WebFlux: `BlockHound.install()` makes a blocking call on a non-blocking thread throw.
- Thread-per-request servers have no loop to stall (`precedents/performance.md § 27`): measure worker-seconds instead.

## Timeout firing

**Fails first when:** a dependency that never answers holds the caller past timeout + margin, or a statement past the database's
timeout is not cancelled.

- **Database:** lower the timeout through the **same configuration path production uses** (the env var or role setting), run `SELECT pg_sleep(<timeout + 1 s>)` through the app's own pool and expect SQLSTATE `57014`; assert the production value separately with `SHOW statement_timeout` on a pooled connection. A lock wait past `lock_timeout` raises `55P03`.
- **Outbound HTTP:** a real socket that accepts and never answers (Node `http.createServer(() => {})`, a Go handler waiting on `r.Context().Done()`). A mock that *raises* a timeout error proves the handler of the error, not that the timeout is configured.

## Class variants

### V25. Sequential awaits of independent I/O: wall-clock with mocked latency / max in-flight

- **Proof**: independent calls each mocked at latency L finish in < 2L, not ≈ k × L
- two calls and three or more; calls inside a branch taken only for some inputs; `for … of` with `await` over independent items
- one dependency failing: `Promise.all` against `allSettled` semantics kept as designed
- control: a dependent pair (cursor pagination, a rate-limited or ordered downstream) stays sequential

### V26. Unbounded fan-out: max in-flight

- `map` + `Promise.all`; `for` + `push` + `allSettled`; `asyncio.gather(*…)`; `create_task` in a loop; a goroutine per item; `parallelStream`; a `CompletableFuture` per item; `Task.WhenAll(Select)`; `Parallel.ForEach` without a max degree; a consumer with unbounded prefetch
- 1,000 items; 0 and 1 item; nested fan-out; retries multiplying the in-flight count; two concurrent requests against a global cap

### V27. Network N+1: call-count scaling

- per-item `fetch` or SDK call (payments, storage, LLM) where a batch API exists; per-item cache `GET` where `MGET` or a pipeline exists
- a per-field resolver calling a service; webhook fan-out per row; a cache-miss loop
- the same at N = 2 and N = 20; a partial cache hit

### V28. Blocking work on the event loop or async runtime: event-loop delay

- **Proof**: the p99 event-loop delay under concurrent requests stays under the stated budget
- Node, beyond `fs.*Sync`: `crypto.pbkdf2Sync` / `scryptSync` / `generateKeyPairSync`, `zlib.*Sync`, `child_process.*Sync`, sync `bcrypt`, large `JSON.parse` / `stringify` or a deep clone, a big `sort`, a template compiled per request, a catastrophic regex
- Python async: `requests` / `urllib`, `time.sleep`, a sync DB driver or ORM call, file I/O, `subprocess`, boto3, a sync Redis client, `asyncio.to_thread` with no limiter
- JVM and .NET: `.block()` or JDBC on a Netty / WebFlux thread; `.Result`, `.Wait()` or `Thread.Sleep` in a handler; `async void`
- the largest realistic payload; the cold call against the warm one; the cost parameter turned up (hash rounds, compression level)

### V34. Outbound timeout: timeout firing

- connect, TLS handshake, DNS, response headers; idle between chunks (a slow drip) against a **total** deadline including the body
- pool acquire; a Redis command; a queue handler's deadline; retries multiplying the total past the caller's own budget
- pass: each fails within deadline + margin, and sockets, handles and pool slots return to baseline
