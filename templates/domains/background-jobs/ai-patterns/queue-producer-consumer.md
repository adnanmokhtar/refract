---
name: queue-producer-consumer
description: "Pattern: queue producer and consumer, outbox in, idempotent worker, failures kept (BullMQ example)"
kind: ai-pattern
---

# Pattern: queue producer and consumer

For a side effect that must survive a crash, work longer than a request, or pacing calls to a slow service.

Order and outbox row commit together → a relay adds to the queue, then marks the row (a crash between the two adds it again: same job id, one job) → the worker sets the tenant, loads the record fresh, returns quietly when it is gone or already done, calls with a key, marks with a condition. A permanent error stops at once and is kept as failed; the rest is retried.

## Idempotency: three layers, the last two hold

1. **Queue**: a job id from the business act. It works only while the old job is stored. A **failed** job kept under a fixed id drops every later attempt to add it, in silence.
2. **State**: read "already done?", then write with a condition.
3. **The outside world**: the same key on every try. The provider has none: write `sending` first, and on a retry ask it what happened.

Test the crash after the call and before the mark.

## Facts

- **Defaults differ.** BullMQ tries once, Celery does not retry unless told, Sidekiq tries 25 times, a RabbitMQ requeue loops. Table: `.claude/templates/snippets/broker-semantics.md`. BullMQ refuses `:` in a custom job id; `UnrecoverableError` ends the tries.
- **A hook after commit** is weaker than an outbox: a crash between the two loses the job.
- **Fairness.** Limits per group in BullMQ are a paid feature. In the open version: a queue for long work, a cap on running jobs per tenant, or a dispatcher that takes turns.
- **Long work.** A parent adds children of a few hundred rows. One job with a cursor saves it in the same transaction as its batch, or a crash repeats or skips one.
- **Order.** Retries and several workers break it. Compare a version on the record, or give one key one worker.
- **Schedules.** Two processes, one timer: claim the run by a unique row (job, planned time). Decide what a missed run does.
- **Pool**: concurrency × processes × connections per job fits the database.
- **Shutdown**: take no new job, let the running one end or hand it back.
- **The full record in a payload** charges yesterday's price. A new shape is accepted beside the old one for a release.
- **Replaying all failed jobs at once** brings the same outage back.
- **A user who waits** gets 202 and a status to follow.
