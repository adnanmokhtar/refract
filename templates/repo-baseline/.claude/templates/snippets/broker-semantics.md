# Broker semantics: the defaults every distributed-systems verdict rests on

One row per fact: how a broker, a client, a retry or lock library or a workflow SDK behaves by default. Open only the
file of the library you found; do not read them all.

| Rows | Open | Holds |
|---|---|---|
| KJ1-KJ9, KA1-KA11, LD1-LD5, GL1-GL5 | [`broker-semantics/kafka.md`](broker-semantics/kafka.md) | kafkajs, confluent, Java and Spring Kafka, librdkafka, Go clients |
| RQ1-RQ9, AW1-AW8, NA1-NA5, RD1-RD5, GP1-GP2 | [`broker-semantics/queues.md`](broker-semantics/queues.md) | RabbitMQ, SQS and SNS, NATS, Redis Streams, Pub/Sub |
| BQ1-BQ10, CY1-CY5, RB1-RB4, LV1-LV2, NT1-NT3, OX1-OX7, ID1-ID9 | [`broker-semantics/jobs.md`](broker-semantics/jobs.md) | BullMQ, Celery, Sidekiq, Rails, Laravel, .NET; § Outbox and CDC; § Stable message ids (every broker) |
| RY1-RY12 | [`broker-semantics/retry.md`](broker-semantics/retry.md) | § Retry and deadline libraries |
| LO1-LO10, SD1-SD8, TM1-TM4, MG1-MG14 | [`broker-semantics/locks-schedulers.md`](broker-semantics/locks-schedulers.md) | locks and leader election, schedulers, clocks, migration runners at boot |
| WK1-WK14 | [`broker-semantics/workflows.md`](broker-semantics/workflows.md) | Temporal, Durable Task, Step Functions, Inngest, Restate, DBOS, Camunda, sagas |
| SZ1-SZ13, EV1-EV3 | [`broker-semantics/events.md`](broker-semantics/events.md) | § Event contracts and event stores: schema tools and their exit codes, tolerant readers, event stores |

## How to use a row

1. A verdict that depends on a default names its row (`BQ2`, `KA7`). A verdict that names none is invalid.
2. Read the **installed** version first. A newer version than the row's, or a change below, means the library's own docs
   are read again before the row decides anything.
3. No tag: read at its source on 2026-10-14. `[K]`: known, not re-read. `[K?]`: uncertain, so prove it in a container
   before you assert it; until then the verdict is Unconfirmed.
4. A managed broker or cache whose server setting is not in the repo is `UNREAD (<service>)`, never the self-hosted
   default.

The proofs are in [`proof-oracles.md`](proof-oracles.md) § Distributed; settled verdicts in
[`precedents/distributed.md`](precedents/distributed.md).

## Dated changes that move findings

| Date | Product | Change | Row |
|---|---|---|---|
| 2023-02-27 | kafkajs | last release (2.2.4) | KJ1 |
| 2025-03 | Kafka 4.0 | Streams `exactly_once` and `exactly_once_beta` removed | KA5 |
| 2025-09-15 | sqs-consumer 14 | a void handler no longer deletes the message | AW4 |
| 2025-11 | Spring Framework 7.0 | core `@Retryable`, a possible second retry layer | RY9 |
| 2025-12-08 | NATS 2.12.1 (Jepsen) | default fsync interval loses acknowledged writes | NA4 |
| 2026-01-06 | MassTransit 9.0 | commercial licence | NT1 |
| 2026-04-23 | RabbitMQ 4.3.0 | `basic.nack` no longer counts toward the quorum limit | RQ2 |
| 2026-07-30 | BullMQ 6.0.0 | legacy `repeat` removed | BQ1 |
| 2026, opt-in | AWS SDKs | new retry behaviour behind `AWS_NEW_RETRIES_2026=true` | RY10 |
| 2026-11-10 | Azure Durable Functions | in-process model support ends | WK8 |
