# memory-growth-scan: test, fix, side effects

For `/perf-fix`. V numbers are in `proof-oracles.md` § Performance. **STOP** means ask first.

| § | Test that fails first | Fix the cause | Also measure |
|---|---|---|---|
| 1 | V32: 1,000 then 10,000 distinct keys, size stays at the cap | `max` with eviction, plus an expiry where staleness matters | hit ratio, latency |
| 2 | listener count back to its start after N connects and drops | keep the handler, remove it on close and on error | missed events |
| 3 | handle or goroutine count back to its start | clear it with its owner; one scheduler at boot | |
| 4 | two users at once, neither sees the other | pass it, or request-scoped storage | |
| 5 | V30: N failing calls, sockets ≤ the pool | consume, cancel or close on every exit; `pipeline` | |
| 6 | V29 with a slow or failing consumer: bytes stay at the cap | wait for the consumer; a cap with a stated policy; failed work to a durable store | throughput, dropped count |
| 7 | heap flat over batches 1, 5, 10 | a new or cleared unit of work per batch | time per batch |
| 8 | V31: allocations per call | copy only what changes; build once | heap |
| 9 | processes × (cap + native) ≤ limit, each term cited | always STOP: show the arithmetic | |
