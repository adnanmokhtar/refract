# Proof oracles: distributed, queues and topics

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

- **BullMQ** (V291, V296): a 1–2 s `lockDuration` in the test worker, a processor that blocks the event loop (`Atomics.wait` on a `SharedArrayBuffer`, or a busy loop) past it; count rows. Run the processor class the module registers (the base class and its subclass), not a copy.
- **Kafka** (V294, V295): Redpanda or `apache/kafka` in a container; two consumers in one group; a handler that sleeps past `max.poll.interval.ms` set low; read committed offsets with the admin client.
- **RabbitMQ** (V293): `rabbitmq:<the repo's 4.x tag>` with the repo's `definitions.json` loaded; publish 1 poison + 100 good; count the dead-letter queue and the redelivery counter (`x-delivery-count`, `x-acquired-count` on ≥ 4.3).
- **SQS** (V292, V296): LocalStack with the queue and redrive policy the IaC declares; a visibility of 2 s; the sqs-consumer version the lockfile pins.
- **Kill points** (V291, V300, V303, V308): a spy that throws, or `process.kill(process.pid, "SIGKILL")` in a child process, placed exactly between the two writes; the restart runs the real relay or consumer.

## Class variants

### V291. Ack, commit or delete before the effect: crash mid-handler (`messaging-scan` §1)

- BullMQ un-awaited processor body or `handle()` in a subclass of a base processor; Bull `done()` first; kafkajs un-awaited `eachMessage`, `resolveOffset` before the effect; confluent-js periodic commit with an early return (KJ7); Spring `acknowledge()` first under `MANUAL_IMMEDIATE`, a raw poll handing records to an executor
- RabbitMQ `noAck: true`, ack first; SQS delete first, Spring Cloud AWS `ALWAYS`, sqs-consumer `alwaysAcknowledge`; NATS `AckNone`, `AckAll` with concurrent handlers, core NATS; Redis Streams `NOACK`, pub/sub
- Celery early ack (CY1), `acks_late` without `reject_on_worker_lost` (a signal-killed child is still acked); OSS Sidekiq `kill -9` (RB1); librdkafka `enable.auto.offset.store=true` (LD1); Azure Service Bus `ReceiveAndDelete`; kafka-go `ReadMessage` with a `GroupID`; franz-go `GreedyAutoCommit`
- pass: `kill -9` after the effect and before the ack → redelivered, effect count 1; kill before the effect → completed once after restart

### V292. At-least-once with no idempotent consumer: duplicate replay (`messaging-scan` §2; `dual-write-scan` §4 corroborates)

- the same message twice sequentially; twice concurrently behind a barrier (read-then-insert dedupe fails here); redelivery after a visibility or lock expiry; a producer retry after a timeout (a new broker id, the same business id); an SNS duplicate arriving as a new SQS message (AW6)
- BullMQ re-add after `removeOnComplete` (BQ4); a reserve keyed on `job.id` (auto), `deliveryTag`, `ReceiptHandle`, an SNS-fed SQS `MessageId`, a Sidekiq `jid` (ID1–ID9); sqs-consumer ≥ 14 handler returning void (AW4); a random `MessageDeduplicationId`
- Kafka EOS consumer with an external DB or HTTP effect (KJ8); Celery `autoretry_for=(Exception,)` on an effect
- pass: 1 effect row or provider call in every variant; the reserve key is a business or publisher-set id

### V293. Poison: requeue loop, no DLQ, swallow-and-ack, whole-batch retry: poison among good (`messaging-scan` §3)

- kafkajs `restartOnFailure` loop (KJ4); Spring `new DefaultErrorHandler()`: the record is skipped, which fails the variant (KA7); a batch listener without `BatchListenerFailedException` (KA8)
- RabbitMQ `nack(msg)` (requeue defaults true, RQ4) on a classic queue and on a quorum queue ≥ 4.3 (RQ2, RQ3); a quorum queue at its limit with no DLX (a silent drop, RQ1); Spring AMQP default requeue (RQ6)
- SQS whole-batch retry, a batch `Failed` list ignored, no redrive, `maxReceiveCount` 1; NATS `Nak()` with `MaxDeliver` -1 (NA1); Redis Streams with no reclaim cap; Watermill nack resend (GL4); MassTransit `DiscardFaultedMessages`; Sidekiq `retry: false` / `dead: false`
- BullMQ swallowed `catch` in the processor; `removeOnFail: true` (BQ3)
- pass: the 100 good drain; the poison lands in a dead-letter queue or failed set **with an alert-able count** after N bounded attempts; nothing is redelivered without bound

### V294. Ordering assumption broken: ordered replay (`messaging-scan` §4)

- kafkajs `Promise.all(batch.messages.map(…))`; a produce with no key; mixed partitioners on one topic (librdkafka CRC32 vs murmur2, LD4; kafkajs `LegacyPartitioner`, KJ6)
- `@RetryableTopic` on an ordered stream (KA11); retry by re-publishing to the tail; RabbitMQ prefetch > 1 with several consumers and no single active consumer
- an SQS FIFO constant or random `MessageGroupId`; BullMQ `concurrency > 1` on a queue whose handler overwrites per-entity state; Java producer idempotence off with `max.in.flight > 5` (KA4); a relay without `ORDER BY` or with parallel publish (V301 owns the relay)
- pass: final state v100 and per-key handler order v1…v100

### V295. Consumer-group rebalance: rebalance during processing (`messaging-scan` §5)

- **Proof**: A slow handler past the poll interval plus a joining member → 1 effect per message, no committed offset past an unprocessed one
- kafkajs `eachBatch` without `heartbeat()` / `isStale()` (KJ3); `max.poll.records × p99 > max.poll.interval.ms` (both terms cited, KA2); manual commits with no `ConsumerRebalanceListener`; a confluent-js handler longer than `rebalanceTimeout` (KJ7)
- pass: per-message effect 1; no committed offset past an unprocessed message; no rebalance storm at the stated load

### V296. Visibility, lock or ack-wait shorter than processing, non-serverless: run past the lock (`messaging-scan` §6; = § Performance V44 probe 1; Lambda → V255)

- **Proof**: A job running 1.5 × the lock, visibility or ack-wait → exactly 1 effect (§ Performance V44 probe 1)
- a BullMQ CPU-bound inline processor at the default `lockDuration` (BQ2), `skipLockRenewal`, `skipStalledCheck`, `maxStalledCount ≥ 2`; a stalled job re-run once at `attempts: 1` (BQ2, [K?] on the installed 6.x)
- sqs-consumer `handleMessageTimeout` without `heartbeatInterval` (AW4); NATS with no `InProgress()`; Celery ETA or countdown > `visibility_timeout` (CY4); Laravel `--timeout ≥ retry_after` (LV2); RabbitMQ `consumer_timeout` (RQ8)
- pass: a job running 1.5 × the timeout produces exactly 1 effect. A fix that only raises the number fails unless the effect is idempotent or a heartbeat holds the lock

### V297. Producer side: fire-and-forget, no confirms, weak acks: broker down or stalled (`messaging-scan` §7)

- an un-awaited `send` / `add` / `publish` (BullMQ, kafkajs, amqplib); a non-confirm channel, no `mandatory`, `persistent: false` (RQ4); `acks` 0 or 1; idempotence disabled explicitly or silently (`retries=0`, `max.in.flight > 5`, `acks` ≠ all: KA4; librdkafka LD2); a batch `Failed` list ignored (AW7)
- **stall-then-recover**: an enqueue bounded by a race timer that answers "refused" while the losing `add` sits in the client's offline queue and lands when the broker returns; a client that retries the refusal without a dedupe key enqueues twice
- pass: with the broker stopped the use case fails visibly or persists to an outbox: never "success" with the message gone; after a stall, one logical enqueue produces one job

### V298. Retention, TTL, eviction drops unprocessed work: expiry, trim, eviction (`messaging-scan` §8)

- `maxmemory-policy` ≠ `noeviction` on the job Redis under memory pressure (BQ6; managed: RD5); Streams `MAXLEN` / `MINID` without `ACKED` on Redis ≥ 8.2 (RD1); RabbitMQ `x-message-ttl` / `x-max-length` with no DLX; an SQS DLQ whose retention ≤ the source's (AW3); JetStream `MaxAge` with `DiscardOld`; quorum dead-lettering at-most-once (RQ7)
- pass: every unprocessed message is processed or dead-lettered: none silently gone

### V299. Unbounded consumer buffering: flood (`messaging-scan` §9; sizing → § Performance V43)

- no `prefetch()` or `prefetch(0)` (RQ4); `XREADGROUP` without `COUNT` (RD3); `Promise.all` over a receive batch; a goroutine per message with no semaphore
- pass: 100 000 published, RSS flat, unacked ≤ prefetch
