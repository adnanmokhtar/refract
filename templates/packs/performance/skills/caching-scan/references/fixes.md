# caching-scan: test, fix, side effects

For `/perf-fix`. V numbers are in `proof-oracles.md` § Performance. **STOP** when what the cache may return changes.

| § | Test that fails first | Fix the cause | Also measure |
|---|---|---|---|
| 1 | V33: change the source, pass the limit, read the new value | an expiry in the wrapper (STOP: the staleness is a decision) | origin load |
| 2 | V33: 100 misses at once, 1 origin call per process | an in-flight map deleted when the load settles, single flight, jitter. Serving stale: STOP | memory |
| 3 | V33: fill as A, read as B, a miss | the missing part, in the **key builder**, not at call sites | hit ratio, memory |
| 4 | write then read through each path; a reader between clear and commit | clear on every path (update, delete, bulk, import), after commit | origin load |
| 5 | fail the origin once, restore, read fresh; a cached 0 is a hit | store successes only; test for absence, not falsiness | origin load |
| 6 | assert headers on the real route; two languages through a proxy | long immutable for hashed assets, `max-age` for public reads, `Vary` for what changes the body | clearing on deploy |
| 7 | fail between cache write and commit | commit, then clear or set from the stored row | |
| 8 | V34: a store that never answers; the request still completes | a request-path client with a command timeout; an error is a miss; `SCAN` | origin load with the cache down |

A cache per process that replicas must agree on is `request-path-scan` §17.
