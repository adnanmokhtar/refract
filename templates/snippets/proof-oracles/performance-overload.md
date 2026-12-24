# Proof oracles: performance, queues and overload

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

A count that does not move between runs proves the defect **exists**; timing only shows what it **costs**. For a cost claim read [`timing.md`](timing.md). Mock a slow downstream at its network edge, never the code under test. Settled questions: [`../precedents/performance.md`](../precedents/performance.md).

## Queue age at a fixed arrival rate

**Fails first when:** the cited arithmetic shows capacity below the arrival rate: workers needed ≈
λ × service time (Little's law) against concurrency × replicas: or concurrency × replicas ×
connections per job exceeds the database pool, or consumers exceed the partition count. The
arithmetic, with every term's `<file:line>` or metric, is a static-fact proof; the run that
confirms it holds a fixed λ for 10 minutes with the `load-test` skill (performance pack): the
oldest-message age stays flat, and doubling consumers roughly doubles throughput up to the cap.
With λ unknown the candidate is Unconfirmed, carrying the metric to read.

## Redelivery

**Fails first when:** a job that outlives its lock or visibility timeout runs twice, a message
delivered twice causes two effects, or one poison message blocks the rest.

| Probe | Pass |
|---|---|
| a job that sleeps 1.5 × the lock or visibility timeout | exactly 1 side effect (count rows or provider calls) |
| the same good message delivered twice | 1 effect |
| 1 poison message among 100 good | the 100 drain; the poison lands in the dead-letter queue after the configured tries |

BullMQ: set `lockDuration` low in the test config and block the processor. SQS: a visibility
timeout shorter than the handler. Celery: `acks_late` with a worker killed mid-task. Kafka: a
batch that outlives `max.poll.interval.ms`.

## Server limits

**Fails first when:** the app closes idle keep-alive connections before the load balancer does
(intermittent 502s), `headersTimeout` is not above `keepAliveTimeout`, a client that sends headers
slowly holds a connection open, or an oversized body is read into memory. The configuration
arithmetic, with both terms cited (the LB idle timeout from the infrastructure code or the
provider's default, the app's keep-alive from code or the runtime default for the installed
version), is the static-fact proof. The runtime checks: a soak through the real load balancer with
idle gaps longer than its idle timeout gives 0 × 502; a slow-header client (`slowhttptest`) is cut
off at the header-read timeout; an oversized body gets 413.

## Admission control

**Fails first when:** with every worker busy, work past the cap is queued without bound instead of
refused. Block the workers (a downstream mock that waits on a latch), submit cap + K items, and
assert the K excess are rejected fast: a 429 or 503 with `Retry-After`, or the executor's
rejection: while memory stays flat; release the latch and the accepted items complete. Cost,
when it matters: an open-model run to twice the measured knee (`load-test`), where goodput
plateaus and the accepted requests' p99 stays under the client's timeout.

## Probe independence

**Fails first when:** the liveness endpoint fails while a shared dependency is down, so the
orchestrator restarts every pod at once. Stop the dependency (or make its client fail) and assert
liveness still returns 200; readiness may fail only where a degraded mode is not offered and that
decision is written down. In a disposable cluster, stop the database for 60 s: no pod restarts.

## Class variants

### V43. Worker concurrency, prefetch, partitions and the scaling signal: queue age at a fixed arrival rate

- **Proof**: At a fixed λ the oldest-message age stays flat, and more consumers raise throughput up to the cap
- concurrency; prefetch or QoS; batch size; concurrency × replicas × connections per job against the database pool
- partitions against consumers; a constant FIFO group key; slow and fast job classes on one queue; a CPU-based autoscaler on an I/O-bound consumer; warm-up lag
- pass: the arithmetic holds with every term cited; oldest-message age flat at a fixed λ; a fast job's wait unchanged by 10 slow ones

### V44. Redelivered jobs: redelivery

- **Proof**: A redelivered, duplicated or over-long job causes exactly one effect; a poison message reaches the DLQ
- visibility timeout against a delayed (ETA) task; lock duration; `max.poll.interval.ms`; an ack deadline
- no dead-letter queue; a whole batch retried for one bad message; at-least-once delivery with no dedupe key on a side effect
- pass: the three probes of § Redelivery

### V45. Inbound server timeouts and limits: server limits

- header read (a slow-header client); body read; response write; keep-alive against the load balancer's idle timeout; `headersTimeout` above `keepAliveTimeout`
- body, multipart and header size limits per route; a WebSocket idle timeout
- pass: 0 × 5xx through an idle-gap soak; the slow client is cut off at the timeout; the oversized body gets 413

### V46. No admission control or load shedding: admission control

- **Proof**: Past the cap, excess work is refused fast instead of queued
- an executor with an unbounded queue; a queue or channel with no maximum; one connection pool shared by every downstream (one slow dependency starves the rest)
- every tenant's job scheduled at the same minute; reconnect loops with no jitter
- pass: cap + K submitted with the workers blocked, and K are refused fast; per-second load around a scheduled minute stays near the steady rate

### V47. Health probe on a shared dependency: probe independence

- liveness that queries the database, pings Redis or calls a downstream; readiness on a shared dependency with no degraded mode written down; a slow boot with no startup probe
- pass: each dependency stopped in turn, liveness still returns 200; no pod restarts while the database is down for 60 s
