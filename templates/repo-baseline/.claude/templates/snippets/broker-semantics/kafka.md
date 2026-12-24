# Kafka defaults

Rows of [`broker-semantics.md`](../broker-semantics.md): how to cite one and what the tags mean is there.

## Kafka: kafkajs and confluent-kafka-javascript

- **KJ1** kafkajs status: 2.2.4, last publish **2023-02-27**, unmaintained. A migration note on any finding, **never a defect on its own**.
- **KJ2** kafkajs commit: `autoCommit` true: the offset is committed after each `eachMessage` **resolves**; `eachBatchAutoResolve` true commits the batch's last offset when `eachBatch` does not throw.
- **KJ3** kafkajs timing: `sessionTimeout` 30 000 · `rebalanceTimeout` 60 000 · `heartbeatInterval` 3 000 ms; a long `eachBatch` must call `heartbeat()`.
- **KJ4** kafkajs handler throw: `retry.retries` 5 (exponential), then `restartOnFailure` (default `async () => true`) restarts from the last committed offset → **a poison message loops forever and blocks the partition**. confluent's compat API: `restartOnFailure` true and not changeable.
- **KJ5** kafkajs producer: `acks` -1 (all) · `idempotent` false ("experimental") · `maxInFlightRequests` null = unlimited.
- **KJ6** kafkajs partitioner: 2.0 made the Java-compatible murmur2 partitioner the default (`DefaultPartitioner`); the old default is `LegacyPartitioner`: a key may land on a different partition than from a pre-2.0 producer.
- **KJ7** confluent compat API: `@confluentinc/kafka-javascript` 1.11.0 (2026-10-07): `autoCommit` is **periodic, every 5 000 ms**, per consumer; `rebalanceTimeout` 300 000 also sets the max poll interval; batch size ≤ 32; partitioner `murmur2_random`; heartbeats automatic.
- **KJ8** Kafka EOS scope: Transactions (`transactionalId`, `idempotent: true`, `maxInFlightRequests: 1`, `sendOffsets`) cover Kafka → Kafka only; a DB write or HTTP call in a transactional consumer is still at-least-once.
- **KJ9** kafkajs concurrency: `partitionsConsumedConcurrently` 1; at any value per-partition order is kept (concurrency is across partitions).

## Kafka: Java client, Spring Kafka, Kafka Streams

- **KA1** Java consumer commit: kafka-clients 4.4.0: `enable.auto.commit` **true** (raw client); the commit happens inside the **next** `poll()` for what the previous poll returned; `auto.commit.interval.ms` 5 000.
- **KA2** Java consumer timing: `max.poll.interval.ms` 300 000 · `max.poll.records` 500 · `session.timeout.ms` 45 000 · `group.protocol` default still `classic` · assignment `[RangeAssignor, CooperativeStickyAssignor]`.
- **KA3** Java isolation: `isolation.level` **read_uncommitted** (librdkafka differs, LD3).
- **KA4** Java producer: `acks` all (since 3.0) · `enable.idempotence` true **only if no conflicting setting is present: with `acks` ≠ all, `retries=0` or `max.in.flight.requests.per.connection` > 5 and idempotence not set explicitly, it is silently disabled** (explicit true + conflict = `ConfigException`) · `max.in.flight` 5 · `retries` `Integer.MAX_VALUE` · `delivery.timeout.ms` 120 000.
- **KA5** Kafka Streams 4: `processing.guarantee` default `at_least_once`; the only other value is `exactly_once_v2`. `exactly_once` and `exactly_once_beta` were removed in 4.0 (2025-03) and fail at startup.
- **KA6** Spring Kafka acks: spring-kafka 4.1.1: forces `enable.auto.commit=false` unless set; default `AckMode.BATCH` (commit after the poll batch); `MANUAL_IMMEDIATE` commits at `acknowledge()`.
- **KA7** Spring `DefaultErrorHandler()`: No-arg = `FixedBackOff(0, 9)`: **10 attempts, no delay**, then the default recoverer **logs and skips with the offset committed**: without a `DeadLetterPublishingRecoverer` the record is dropped. Not retried: `DeserializationException`, `MessageConversionException`, `ConversionException`, `MethodArgumentResolutionException`, `NoSuchMethodException`, `ClassCastException`.
- **KA8** Spring batch listener: Any exception other than `BatchListenerFailedException(index)` retries the **whole batch**.
- **KA9** Spring DLT: `DeadLetterPublishingRecoverer` publishes to `<topic>-dlt`, **same partition number** (the DLT needs ≥ the source's partitions; since 2.7 a missing partition falls back to Kafka's choice).
- **KA10** Spring Kafka + DB: `ChainedKafkaTransactionManager` is deprecated; Kafka + DB transaction synchronisation is best-effort 1PC, not atomic: a dual write.
- **KA11** `@RetryableTopic`: Non-blocking retry topics give up per-key ordering (records move to retry topics while later ones proceed). `[K?]`

## Kafka: librdkafka family and Go clients

- **LD1** librdkafka offset store: v2.16.0 (2026-10-06), used by Confluent.Kafka (.NET), confluent-kafka-python and -go, node-rdkafka: **`enable.auto.offset.store` true stores the offset of the last message *handed to the application***, so the background auto-commit can commit a message still being processed; a crash mid-handler loses it. Fix: `false` + `StoreOffset()` after processing.
- **LD2** librdkafka idempotence: `enable.idempotence` **false** (Java: true).
- **LD3** librdkafka isolation: `isolation.level` **read_committed** (Java: read_uncommitted).
- **LD4** librdkafka partitioner: **`consistent_random` (CRC32)**; Java and kafkajs 2.x hash with murmur2: the same key lands on different partitions when both write one topic. Fix: `partitioner=murmur2_random`.
- **LD5** librdkafka timing: `session.timeout.ms` 45 000 · `max.poll.interval.ms` 300 000 · auto-commit every 5 000 ms on a background thread.
- **GL1** kafka-go: v0.4.51: **`ReadMessage` with a `GroupID` commits at read**, before the handler; explicit mode is `FetchMessage` + `CommitMessages`, cumulative per partition (committing 3 commits 1–2).
- **GL2** franz-go: v1.22.2: default autocommit commits what the **previous** poll returned; `GreedyAutoCommit` commits everything polled (the docs warn of loss); `AutoCommitMarks` + `MarkCommitRecords` for async work.
- **GL3** sarama: v1.61.1: `Consumer.Offsets.AutoCommit.Enable` true commits **marked** offsets; `MarkMessage` before processing commits unprocessed work. `[K?]`
- **GL4** Watermill Kafka: v1.5.3: the router acks on `nil` and nacks on error; the Kafka subscriber **re-sends a nacked message after `NackResendSleep` (100 ms) forever** unless a `Retry` or `PoisonQueue` middleware ends it.
- **GL5** kafka-go balancers: The `Writer`'s **default `Balancer` is round-robin** (the key is ignored, as with `LeastBytes`); `Hash` and `ReferenceHash` use FNV-1a (sarama's hash partitioner); `CRC32Balancer` matches librdkafka's default; only **`Murmur2Balancer`** matches the Java client and kafkajs: so a kafka-go producer beside a Java producer on one topic needs `Murmur2Balancer` and a key (LD4).
