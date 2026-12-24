---
name: queue-producer-consumer
description: "Pattern: queue producer and consumer, outbox in, idempotent worker, failures kept (BullMQ example)"
kind: ai-pattern
---

# Pattern: queue producer and consumer

**Use it** for a side effect that must survive a crash, for work longer than a request, or to pace calls to a slow service. **Not** for quick work inside the process, for metrics you may lose, or for an answer the user is waiting on.

```ts
// Producer: the order and the intent to send commit together.
await db.transaction(async (tx) => {
  await orders.insert(tx, order);
  await outbox.insert(tx, { id: newId(), topic: "confirmation", orderId: order.id, tenantId: order.tenantId });
});

// Relay: adds to the queue, then marks the row. A crash between the two adds it again: same jobId, one job.
await queue.add("send", { orderId, tenantId }, {
  jobId: `confirmation-${orderId}`,                      // BullMQ refuses ":" in a custom id
  attempts: 5, backoff: { type: "exponential", delay: 2_000, jitter: 0.5 },
  removeOnComplete: { age: 86_400 }, removeOnFail: false,   // a removed job no longer blocks a duplicate
});

// Worker
new Worker("confirmation", async (job) => tenant.run(job.data.tenantId, async () => {
  const order = await orders.find(job.data.orderId);
  if (!order || order.confirmationSentAt) return;        // gone, or already done
  try {
    await mail.send(order, { idempotencyKey: `confirmation-${order.id}`, signal: AbortSignal.timeout(20_000) });
  } catch (e) {
    if (isPermanent(e)) throw new UnrecoverableError(String(e));   // no more tries, kept as failed
    throw e;                                                        // retried with backoff
  }
  await orders.markConfirmationSent(order.id);           // WHERE confirmation_sent_at IS NULL
}), { connection, concurrency: 10 });
```

## Idempotency

Three layers; the last two are the ones that hold.

1. **Queue**: a job id from the business act. Works only while the old job is still stored.
2. **State**: read "already done?", then write with a condition.
3. **The outside world**: the same key on every try. If the provider has no key, write `sending` first, and on a retry ask the provider what happened.

A crash after the call and before the mark is the case to test.

## The choices

- **Defaults differ.** BullMQ tries once, Celery does not retry unless told, Sidekiq tries 25 times, a RabbitMQ requeue loops. Table: `.claude/templates/snippets/broker-semantics.md`.
- **Fairness.** Limits per group in BullMQ are a paid feature. In the open version: a queue for long work, a cap on running jobs per tenant, or a dispatcher that takes turns.
- **Long work.** A parent adds children of a few hundred rows. One job with a cursor saves the cursor in the same transaction as its batch, or a crash repeats or skips one.
- **Order.** Retries and several workers break it. Compare a version on the record, or give one key one worker.
- **Schedules.** Two processes, one timer: claim the run by a unique row (job, planned time). Decide what a missed run does.
- **Which broker.** What you already run. SQS when nobody wants to run one; Kafka when many readers replay a stream, not for jobs.

## What goes wrong

| Seen | What it does |
|---|---|
| `queue.add()` inside the transaction | the worker starts before the row exists |
| `catch (e) { log(e) }` | "completed", and nothing was done |
| the full order in the payload | yesterday's price is charged |
| a failed job with a fixed id | every later attempt to add it is dropped in silence |
| replay all failed jobs at once | the same outage again |

Rule: `.claude/rules/job-design.md`.
