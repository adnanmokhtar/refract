---
name: circuit-breaker
description: "When a circuit breaker earns its place, where each of its numbers comes from, and what the caller gets while it is open."
kind: ai-pattern
pack: distributed-systems
---

# Pattern: Circuit Breaker

> **Hard rule:** a breaker goes where a slow or failing dependency can use up the caller's time or a shared pool. It has a name, its own numbers, a metric, and a decided answer for when it is open. One breaker for unrelated dependencies, or one with no such answer, is worse than none.

**Use it** on busy calls to a service that can be slow. **Not** for calls inside a process, for a handful of calls a minute (there is nothing to measure), or for a queue consumer that already waits and retries: record `n-a` and why. A timeout comes first; a breaker without one never sees a failure.

**The open answer is the design:** an old value marked old, a queue, a smaller page, or a clear error. Only the breaker's own "open" error takes that path; any other error travels on.

## Config per dependency

Each number comes from that dependency. If they are not known, stop and measure.

| Number | Comes from | Wrong when |
|---|---|---|
| failure share | its normal error rate: above the noise, below what breaks your own target | "50%" on one that normally fails 0.01% |
| window | how many calls it gets, not how long; with a minimum number of calls | two unlucky calls trip it |
| open time | how long its incidents last | shorter: it becomes a slow retry |
| timeout | the **caller's** budget less the rest of the request | its p99, so you inherit its slow tail |

Alert when it stays open. It sits inside the one retrying layer. Use the project's library, never your own: cockatiel or opossum, Resilience4j, Polly, gobreaker or failsafe-go, pybreaker, Stoplight.
