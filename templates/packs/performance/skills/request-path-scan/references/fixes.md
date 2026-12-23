# request-path-scan: test, fix, side effects

For `/perf-fix`. V numbers are the variant lists in `proof-oracles.md` § Performance. **STOP** means ask first.

| § | Test that fails first | Fix the cause | Also measure |
|---|---|---|---|
| 1 | V25: three mocks at latency L end in under 2L | run them together, error behaviour kept | downstream rate, errors, pool |
| 2 | V26: peak in flight ≤ the cap at 1,000 items, and with two requests at once | a limiter; a global one when it protects a downstream | throughput at the cap |
| 3 | V27: same number of calls at N = 2 and N = 20 | the batch call, `MGET`, a per-request loader. Not N calls in parallel | payload size, batch limit |
| 4, 5 | V28: event-loop delay near the control under load | the async API, a worker pool, a job | throughput, memory |
| 6 | V29: memory high-water at 10 × the payload | stream with a cap before the bytes are held; compress | total time, errors mid-stream |
| 7 | V30: sockets over N calls ≤ the pool size | one client per process; per-tenant settings per call | pool waits, tenant settings |
| 8, 9 | V31: allocations per call | build once; guard and format lazily | heap |
| 10 | V26 on the downstream: 1 before | copy under the lock, call outside; a lock per key | the rule the lock protected |
| 11 | V35: time at N and 10N, count operations if you can | a Set or Map; `/design-algorithm --from-audit` (algorithms) when installed | memory |
| 12 | V34: a socket that never answers is dropped in time; a slow drip too | a total deadline in the client factory, passed on. Production values: STOP | errors on slow but valid calls |
| 13 | V45: both numbers cited, then an idle soak | keep-alive above the proxy, header and body limits. Proxy: STOP | 5xx in the soak |
| 14 | V46: excess is refused fast | a bounded queue that sheds. The refusal answer: STOP | shed rate |
| 15 | V47: liveness is 200 with the dependency down | liveness checks the process only. Manifest: STOP | restarts |
| 16 | V36: log in on A, use B, no 401 | a shared store. STOP | sessions across a kill |
| 17 | V37: write on A, read on B | the shared store or the database is the truth. A new store: STOP | latency |
| 18 | V38: 30 requests at limit 10 give 10 | the limiter's shared store; a unique constraint; a fencing token | false refusals |
| 19 | V39: upload on A, read on B | object storage. STOP | old files |
| 20 | V40: 5 ticks give 5 runs; kill the holder | a database lock as siblings do, before the first effect. A new process or release job: STOP | missed ticks |
| 21 | V41: event on B reaches a client on A | the broker adapter. STOP when new | delivery time |
| 22 | V42: enqueue 100, kill, all 100 complete | the queue or outbox the repo has; new: STOP | throughput |
| 23 | V43: queue age flat at a fixed rate | concurrency from rate × service time; split queues. Production values: STOP | database pool |
| 24 | V44: delivered twice, one effect; run past the lock; one poison message | a reserve in the effect's transaction; lock above the longest run; bounded retries, dead letters | dead-letter rate |

Two replicas: `proof-oracles.md` § "Two replicas behind round-robin". Show the alternation first, in a disposable environment.
