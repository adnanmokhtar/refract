---
name: backpressure
description: 'Pattern: Backpressure (bounded queues, load shedding, bulkheads, adaptive concurrency)'
kind: ai-pattern
pack: distributed-systems
---

# Pattern: Backpressure

> **Hard rule:** every queue, buffer and pool has a limit, and when it is full it **refuses or drops by a stated rule**. Never grow in memory, never wait without end, never one pool for all dependencies, never retries with no cap.

**Use it** wherever work can arrive faster than it is done. **Not needed** for one worker that takes one item at a time; its pool still has a limit. A buffer with no limit does not absorb the load: it crashes later, with everything in it.

## Shape

```ts
const slots = new Semaphore(50);              // one per dependency, sized from its own latency
async function charge(req) {
  if (!slots.tryAcquire()) throw new Busy({ retryAfter: 2 });   // 503 + Retry-After
  try { return await payments.charge(req, { signal: AbortSignal.timeout(2_000) }); }
  finally { slots.release(); }
}
```

- **When full, choose one:** refuse (429 or 503), drop the oldest, drop the newest, or wait with a limit. Drop prefetch and analytics before what a user waits for.
- **Limit work in flight**, not only the rate: arrivals × seconds each = slots needed. Adaptive limits grow slowly and fall fast.
- **One pool per dependency** (a bulkhead), so a slow one cannot stop the others. Its timeout gives the slot back.
- **Consumers** pull what they can finish: prefetch, `max.poll.records`, credits.
- A retry uses the same slots, and one layer retries.

## Wrong

A buffer with no limit fed by something faster. A worker that takes what it cannot serve. One pool shared by every dependency. "It will not grow" with no limit to point at.

Missing pools and caps are found by performance `request-path-scan`; broker prefetch by `messaging-scan` § 9. See also `circuit-breaker.md`, `outbox.md` (a durable queue in place of memory).
