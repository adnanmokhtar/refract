---
name: backpressure
description: "What to do when work arrives faster than it is done: a limit on every queue, buffer and pool, and a stated rule for when it is full. One pool per dependency."
kind: ai-pattern
pack: distributed-systems
---

# Pattern: Backpressure

> **Hard rule:** every queue, buffer and pool has a limit, and when it is full it **refuses or drops by a stated rule**. Never grow in memory, never wait without end, never one pool for all dependencies, never retries with no cap.

Use it wherever work can arrive faster than it is done. A buffer with no limit does not absorb the load: it crashes later, with everything in it.

- **When full, choose one:** refuse (429 or 503 with `Retry-After`), drop the oldest, drop the newest, or wait with a limit. Drop prefetch and analytics before what a user waits for.
- **Limit work in flight**, not only the rate: arrivals × seconds each = slots needed. Adaptive limits grow slowly and fall fast.
- **One pool per dependency** (a bulkhead), sized from its own latency. Its timeout gives the slot back, in a `finally`.
- **Consumers** pull what they can finish: prefetch, `max.poll.records`, credits.
- A retry uses the same slots, and one layer retries.

**Wrong:** "it will not grow", with no limit to point at.

Missing pools and caps are found by performance `request-path-scan`; broker prefetch by `messaging-scan` § 9. See also `circuit-breaker.md`, `outbox.md` (a durable queue in place of memory).
