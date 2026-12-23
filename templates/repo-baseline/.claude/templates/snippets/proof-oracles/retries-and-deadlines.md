# Proof oracles: distributed, retries and deadlines

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Drive the failure (a duplicate, a kill between two writes, a paused holder, a stepped clock) against the **real broker or store in a container**, at the versions the repo pins. A faked queue or a stubbed client proves nothing. Tier **C** is a container, **T** a tool exit, **S** a static fact with both ends, **L** a live read-only read under `--live`.

- Name the [`../broker-semantics.md`](../broker-semantics.md) row a default rests on. A managed broker's setting that is not in the repo is `UNREAD`.
- Fake timers are fine for client backoff and clock skew, never for Redis TTL, BullMQ locks, SQS visibility or `AckWait`: set those to 1 to 2 s and wait.
- One clean delivery still gives exactly one effect. A fix that turns a duplicate into a loss (`attempts: 1`, at-most-once ack, `removeOnFail: true`) fails, unless a written decision covers it.
- Never the user's brokers or cloud. Any call that may run `kubectl` or `helm` first sets `KUBECONFIG` to an empty scratch file; SQS and SNS run on LocalStack.

Settled questions: [`../precedents/distributed.md`](../precedents/distributed.md).

## Container harness

One harness shape covers most slots: start the broker and the store, put Toxiproxy between the
service and each when a fault needs injecting, drive the failure, count the effects in the store.
The container images and client versions are the ones the repo pins (gate 3).

```ts
// vitest + testcontainers (Node); the same shape exists for Java, Go, .NET and Python
import { GenericContainer, Network } from "testcontainers";
const net = await new Network().start();
const redis = await new GenericContainer("redis:7-alpine").withNetwork(net).withExposedPorts(6379).start();
const pg = await new GenericContainer("postgres:16").withNetwork(net)
  .withEnvironment({ POSTGRES_PASSWORD: "x" }).withExposedPorts(5432).start();
// V292: deliver the same logical message twice, then twice behind a barrier
await handler(msg); await handler(msg);
await Promise.all([handler(msg2), handler(msg2)]);
expect(await countEffects(pg, msg.businessId)).toBe(1);
expect(await countEffects(pg, msg2.businessId)).toBe(1);
```

- **Kill points** (V291, V300, V303, V308): a spy that throws, or `process.kill(process.pid, "SIGKILL")` in a child process, placed exactly between the two writes; the restart runs the real relay or consumer.

## Class variants

### V304. Retry IF and cap: fault-injected retry (`retry-deadline-scan` §1–§2; money → security)

- a permanent error (validation, 4xx, deserialisation) retried: tenacity `@retry` without `retry=` (RY1), Polly default `ShouldHandle` (RY6), Resilience4j default predicate (RY8), Spring 7 `@Retryable` without `includes` (RY9), BullMQ with no `UnrecoverableError` and no classification before the throw, Temporal activities with no non-retryable types (WK6)
- no cap: bare tenacity; p-retry `forever` / `retries: Infinity`; Celery `max_retries=None` (CY3); redlock `retryCount: -1` (LO2); the Temporal default activity policy; `while (true) { try … catch { continue } }` with retry vocabulary; a negative configured cap read as infinite
- pass: permanent → 1 attempt; persistent transient → attempts ≤ the stated cap, then surfaced or dead-lettered

### V305. Backoff and jitter: fake clock (`retry-deadline-scan` §3; `THR-RES-RETRY`)

- zero delay: axios-retry default (RY3), Spring Kafka `DefaultErrorHandler()` (KA7), MassTransit `r.Immediate(n)`; constant: Polly (RY6), Resilience4j (RY8); unjittered exponential: p-retry (RY2), go-retryablehttp (RY5); BullMQ `attempts` with no `backoff` (BQ2); Polly `UseJitter = false`
- pass: under a fake clock the gaps grow, are capped, and two clients' schedules differ

### V306. Retries multiplied across layers: downstream call count (`retry-deadline-scan` §4)

- an AWS SDK call (3 attempts, RY10) inside a p-retry / tenacity / Polly loop; `ConfigureHttpClientDefaults(…AddStandardResilienceHandler())` plus a per-client handler (RY7); `@Retryable` around a `@KafkaListener` with its own error handler; job `attempts` × a client's `retry.attempts` × broker redelivery × activity retry
- pass: one failing user action produces ≤ the stated budget of downstream calls, counted on the mock; exactly one layer retries

### V307. Retry of a non-idempotent call: succeed-then-lose-the-response (`retry-deadline-scan` §5; proxy retries → V284; money → security)

- POST through go-retryablehttp (RY5); the .NET standard handler without `DisableForUnsafeHttpMethods()` (RY7); `axiosRetry(client)` on a network error, or a `retryCondition` admitting POST (RY3); an idempotency key minted inside the retry callback; job or activity retry around a provider call with no key from the business id; Celery autoretry on a charge
- pass: the response lost after success → the retry carries the same idempotency key, and the provider records 1 effect

### V308. State not reset, or a retry repeats an earlier step: partial work on attempt 1 (`retry-deadline-scan` §6)

- a retry wrapper outside the unit of work it retries; a reused request stream; an ORM session reused after a failed flush; a double-incremented attempt counter; a handler with two external effects and no per-step checkpoint; a zombie original and its retry writing one key (a deadline that does not abort, `precedents/distributed.md` § 36)
- pass: attempt 2 succeeds and leaves exactly one result; the first effect is not repeated

### V309. Deadline propagation and timeout order: deadline budget (`retry-deadline-scan` §7–§8; the platform chain → V282)

- gRPC Node or Python outbound without the inbound deadline (RY11); a user-facing command enqueued with no `expiresAt`, consumed hours later; a worker that ignores a deadline header; a per-attempt deadline that rejects without aborting
- inner timeout × attempts + backoff ≥ the outer budget across queue → worker → downstream; Temporal Start-To-Close ≥ the workflow's business deadline
- pass: the outbound budget ≤ the remaining budget; the callee stops within a margin of cancel; expired commands are dropped or dead-lettered; the arithmetic, both terms cited, leaves margin
