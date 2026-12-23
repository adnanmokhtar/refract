# RabbitMQ, SQS, NATS, Redis Streams and Pub/Sub defaults

Rows of [`broker-semantics.md`](../broker-semantics.md): how to cite one and what the tags mean is there.

## RabbitMQ

- **RQ1** Quorum delivery limit: Default delivery limit **20 since 4.0**; over it the message is **dropped unless a DLX is configured**; `x-delivery-limit=-1` disables it.
- **RQ2** 4.3 nack change: From 4.3 the limit is evaluated on `delivery-count`, incremented **only for failures**: `basic.reject`, AMQP 1.0 `rejected` / `modified` with `delivery_failed=true`, a channel or session crash with pending deliveries. **`basic.nack` (AMQP 0.9.1) does not increment it → a nack-requeue loop is unbounded.** 4.3 adds the `x-acquired-count` header.
- **RQ3** Classic queues: No delivery limit at all: a requeue loop runs forever. `[K]`
- **RQ4** amqplib: 2.2.0 (2026-09-28): `consume` `noAck` false · `nack(msg, allUpTo, requeue)` / `reject(msg, requeue)` **requeue true when omitted** · `prefetch` never called (or `prefetch(0)`) = **unlimited** · `publish` has no confirm unless `createConfirmChannel()` + callback / `waitForConfirms()`. 1.1.0 added built-in connection recovery.
- **RQ5** pika: 1.4.4: `basic_nack` / `basic_reject` `requeue=True` by default.
- **RQ6** Spring AMQP: `AcknowledgeMode.AUTO` (ack after the listener returns) · **`defaultRequeueRejected` true** (an exception requeues) · prefetch 250.
- **RQ7** Quorum dead-lettering: `dead-letter-strategy` default **at-most-once**; at-least-once needs `overflow: reject-publish` and a DLX.
- **RQ8** `consumer_timeout`: 30 min; exceeded → the channel is closed and its unacked deliveries requeued; per queue via policy or `x-consumer-timeout`; **4.3: quorum queues only**.
- **RQ9** Mirroring: Classic queue mirroring (`ha-mode` policies) removed in 4.0: such a policy is dead configuration. `[K]`

## AWS SQS and SNS (non-Lambda consumers; Lambda event sources are infrastructure's)

- **AW1** Visibility: Default **30 s**; extended by `ChangeMessageVisibility` (a heartbeat); hard cap 12 h from the first receive. A standard queue may deliver a message more than once even within the window.
- **AW2** FIFO: The next message in a `MessageGroupId` is withheld while one is in flight (a constant group id serialises the queue); dedupe window **5 min**, tracked even after delete.
- **AW3** DLQ: `maxReceiveCount` in the redrive policy (1 dead-letters transient failures); a **standard-queue DLQ keeps the original enqueue timestamp**, so its retention must exceed the source's; with `maxReceiveCount` > 3 a message received ≥ 3 times goes to the back of the queue.
- **AW4** sqs-consumer ≥ 14: **A message is deleted only when `handleMessage` returns it** (same `MessageId`): an `async` handler with no `return` is reprocessed after the visibility timeout until `maxReceiveCount`, then dead-lettered despite success. `alwaysAcknowledge: true` deletes whatever the return; `terminateVisibilityTimeout` true = immediate hot retry; `heartbeatInterval` extends visibility; `handleMessageTimeout` rejects the wait while the handler keeps running, a duplicate. Since 14.0.0 (2025-09-15).
- **AW5** Spring Cloud AWS SQS: 4.2.0: `AcknowledgementMode` default `ON_SUCCESS`; `ALWAYS` acks on error (a loss).
- **AW6** SNS → SQS duplicate: A duplicate SNS delivery arrives as a **new SQS message with a new SQS `MessageId`**; the dedupe key is the SNS `MessageId` or an application event id. `[K?]`
- **AW7** Batch APIs: `SendMessageBatch`, `DeleteMessageBatch`, `ChangeMessageVisibilityBatch`, SNS `PublishBatch` return 200 with a per-entry `Failed` list; ignoring it is silent loss (send) or silent redelivery (delete). `[K]`
- **AW8** In-flight limit: About 120 000 in flight per standard queue: short polling errors with `OverLimit`, long polling silently returns nothing.

## NATS, Redis Streams, Google Pub/Sub

- **NA1** JetStream consumer: nats-server 2.15.1: `AckWait` 30 s · `MaxAckPending` 1 000 · **`MaxDeliver` -1 = unlimited redelivery** (a poison message every `AckWait`, or at once on `Nak()`) · `InProgress()` resets `AckWait` · `Term()` stops redelivery.
- **NA2** JetStream ack policy: nats.go v1.54.0 `jetstream`: `AckExplicit` is the default; `AckAll` acks everything below the acked sequence (with concurrent handlers that acks unprocessed messages); `AckNone` is at-most-once. Core NATS (`Subscribe`/`Publish`) is at-most-once with no persistence.
- **NA3** JetStream dedupe: Stream duplicate window **2 min** for `Nats-Msg-Id`.
- **NA4** NATS durability: Jepsen, NATS 2.12.1 (2025-12-08): JetStream lost acknowledged writes under crashes because by default it fsyncs about every **2 minutes**, not before the ack; `sync_interval: always` is the durable setting.
- **NA5** nats npm: `nats` 2.29.3 is deprecated ("package moved"); the v3 split packages are `@nats-io/transport-node`, `@nats-io/jetstream`.
- **RD1** Streams trimming: Trim default `KEEPREF` deletes entries even while pending (the PEL keeps dangling ids); `ACKED` / `DELREF` trim conditions exist **since Redis 8.2**.
- **RD2** Streams idempotence: `XADD … IDMP` / `IDMPAUTO` (idempotent production) since **8.6**; `XNACK` since **8.8.0**.
- **RD3** Streams consumption: `XREADGROUP` without `COUNT` returns everything available; `NOACK` keeps entries out of the PEL (at-most-once); `XAUTOCLAIM` (6.2+) increments the delivery count. Redis pub/sub is fire-and-forget.
- **RD4** Redis key expiry: Expiry uses the **wall clock**: a clock jump can expire a lock early.
- **RD5** Managed Redis / Valkey: The `maxmemory-policy` default of ElastiCache, Memorystore and DigitalOcean Managed Caching is **not** taken from memory: `UNREAD (<service>)` unless a parameter group is in the repo. `[K?]`
- **GP1** Pub/Sub DLQ: `max_delivery_attempts` default 5 (range 5–100), counted best-effort; works only when the Pub/Sub service agent has publisher on the DLQ topic and subscriber on the source subscription.
- **GP2** Pub/Sub exactly-once: Pull / StreamingPull only, one region; learn the ack result with `ackWithResponse()`; publish-side duplicates still occur (a client publish retry makes a new id). Default ack deadline 60 s.
