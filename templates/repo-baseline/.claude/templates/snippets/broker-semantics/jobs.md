# Job systems, outbox and stable message ids

Rows of [`broker-semantics.md`](../broker-semantics.md): how to cite one and what the tags mean is there.

## BullMQ and Bull (Node)

- **BQ1** BullMQ 6.0: 6.0.0 (2026-07-30) **removed legacy repeatable jobs** (the `repeat` option, `Repeat`, `getRepeatableJobs`, `removeRepeatable*`; deprecated in 5.16.0) for `upsertJobScheduler(id, repeatOpts, template)`, an upsert by id. Also removed: `Queue#client`, `Worker#blockingClient`. Added a PostgreSQL backend.
- **BQ2** BullMQ worker defaults: `concurrency` 1 · `lockDuration` 30 000 ms · `lockRenewTime` = `lockDuration / 2`, renewed **on the event loop** (CPU-bound synchronous work blocks it) · `stalledInterval` 30 000 ms · **`maxStalledCount` 1** (a stalled job is moved back to wait once, a second execution, then failed) · **`attempts` 1** (no retry) · no `backoff` → a retry runs immediately.
- **BQ3** BullMQ retention: `removeOnComplete` / `removeOnFail` default: keep forever. The failed set is the dead-letter store; `removeOnFail: true` discards it. A count (`removeOnComplete: 1000`) keeps the last N.
- **BQ4** BullMQ `jobId`: Adding a job with an existing id is ignored, **but a removed job (manual, `removeOnComplete`, `removeOnFail`) is no longer a duplicate**: the same id can be added again. Custom ids must not contain `:` or be all digits.
- **BQ5** BullMQ `deduplication`: `{ id }` dedupes only while the first job is not completed or failed; `{ id, ttl }` is a throttle window; with `extend`/`replace` + delay a debounce. An admission filter, **not** an idempotency key for the effect.
- **BQ6** BullMQ on Redis: Correct only with `maxmemory-policy noeviction` (any LRU/LFU/volatile policy can silently delete job keys); workers need ioredis `maxRetriesPerRequest: null`.
- **BQ7** BullMQ `QueueScheduler`: Required in 1.x for stalled and delayed jobs; removed in 2.0: `new QueueScheduler(` in a ≥ 2.0 repo is dead code or a build error. `[K?]`
- **BQ8** BullMQ flows: A child that fails without `failParentOnFailure`, `ignoreDependencyOnFailure` or `removeDependencyOnFailure` leaves the parent in `waiting-children`. `[K?]`: that no timeout releases it.
- **BQ9** Bull (legacy): 4.16.5 (2024-12-18), maintenance mode (bug fixes only); same lock and stall defaults; `process(n, fn)` concurrency; a `done()` call ends the job.
- **BQ10** BullMQ custom backoff: A `backoff.type` other than `fixed` and `exponential` (`custom`, a typo) needs the **worker's** `settings.backoffStrategy`. Without it (read at 6.3.4) a retryable failure throws `Unknown backoff strategy <type>` before any state is written: the worker emits **`error`, not `failed`**; the stalled check runs the job again after `lockDuration`, then fails it once with `job stalled more than allowable limit` and `attemptsMade` 1. The job's `attempts` and backoff never apply, and a handler that dead-letters on `attemptsMade >= attempts` never does. V293 settles a given worker.

## Python, Ruby, PHP and .NET job systems

- **CY1** Celery ack: celery 5.6.3: **`task_acks_late` False** (acked on receipt, before running: a crash loses the task) · `task_reject_on_worker_lost` False (with `acks_late`, a task whose worker process died is still acked) · `task_acks_on_failure_or_timeout` True.
- **CY2** Celery prefetch: `worker_prefetch_multiplier` 4 · `worker_cancel_long_running_tasks_on_connection_loss` False (with `acks_late`, a broker connection loss redelivers tasks still running).
- **CY3** Celery retry: `autoretry_for` none · `max_retries` 3 (`None` = forever) · `default_retry_delay` 180 s · `retry_backoff` False · `retry_backoff_max` 600 s · `retry_jitter` True.
- **CY4** Celery visibility: Redis and SQS transports: **`visibility_timeout` 1 h**; an ETA, countdown or retry delay longer than it is redelivered and executed again.
- **CY5** Celery after commit: `delay_on_commit()` since 5.4 (Django): enqueue at `transaction.on_commit`: no phantom, the loss window stays (OX5).
- **RB1** Sidekiq: 8.1.7 (OSS): concurrency 5 · shutdown timeout 25 s · retries 25 · Dead set 10 000 jobs / 6 months. `BasicFetch` pops the job; a graceful shutdown re-pushes unfinished jobs, a **crash (`kill -9`, OOM) loses in-progress jobs**: `super_fetch` is Sidekiq Pro. `[K?]`: the loss-on-crash wording.
- **RB2** Sidekiq options: `retry: false` discards a failing job; `dead: false` discards an exhausted one instead of moving it to Dead. `[K?]`
- **RB3** Rails after-commit enqueue: Per-job `enqueue_after_transaction_commit` default false in 8.1; Rails main (8.2, unreleased on 2026-10-14) enqueues after commit by default for `load_defaults "8.2"`.
- **RB4** Solid Queue / GoodJob: Enqueue is atomic with the app's transaction only when the queue tables share its connection: GoodJob uses the app's connection by default; Rails 8's Solid Queue setup uses a separate `queue` database. `[K?]`
- **LV1** Laravel queues: laravel/framework 13.36.0; skeleton `config/queue.php`: `retry_after` 90 (database, redis, beanstalkd) · `after_commit` false · `queue:work` `--timeout=60 --tries=1 --backoff=0`.
- **LV2** Laravel timing: `--timeout` must be several seconds shorter than `retry_after`, or a running job is released and processed twice; `$tries = 0` = unlimited. `[K?]`
- **NT1** MassTransit licence: **9.x is commercial** (since 2026-01-06); 8.x stays Apache-2.0. "Upgrade to 9" is never a fix.
- **NT2** MassTransit outbox: `UseInMemoryOutbox` is **not durable**; the EF Core / Mongo transactional outbox writes in the business transaction; the bus outbox's delivery `ConcurrentDeliveryLimit` is 1. A `Publish` after the last `SaveChangesAsync` under the bus outbox is never persisted. `[K?]`: the publish-after-save loss.
- **NT3** .NET defaults: MassTransit: no retry unless configured, faults to `<queue>_error`; Azure Service Bus: `AutoCompleteMessages` true, `ReceiveAndDelete` = at-most-once, `MaxDeliveryCount` 10; NServiceBus: 5 immediate + 3 delayed retries. `[K]`

## Outbox and CDC

- **OX1** Debezium Outbox Event Router: debezium 3.7: columns `id, aggregatetype, aggregateid, type, payload`; **Kafka key = `aggregateid`** (per-aggregate order); the event id goes to header `id`; an UPDATE on the outbox → `table.op.invalid.behavior` **warn**; `route.tombstone.on.empty.payload` false.
- **OX2** Debezium delivery: A connector restart resumes from the last committed source offset and re-emits what followed (at-least-once); `snapshot.mode=initial` emits every existing row as a read (`op=r`). `[K]`
- **OX3** Debezium tombstones: `tombstones.on.delete` default true on source connectors. `[K?]`
- **OX4** Spring Modulith registry: 2.1.1: publication rows written in the business transaction, completed only on listener success; the **staleness monitor is off by default**; `republish-outstanding-events-on-restart` default believed false; `@Externalized` lacks outbox guarantees (use `externalization.mode=outbox`). `[K?]`: the republish default.
- **OX5** After-commit helpers: Celery `delay_on_commit`, Rails after-commit enqueue, Laravel `afterCommit`, Sidekiq `after_commit` remove the phantom (database V8) and **keep the loss window** (a crash after commit, a broker down).
- **OX6** `@nestjs/cqrs`: 12.1.0: `EventBus` is in-process only: no outbox, no durability; `@Saga()` runs in memory with no compensation.
- **OX7** DB-backed queues: GoodJob / Solid Queue enqueue is a built-in outbox only on the app's own connection (RB4). `[K?]`

## Stable message ids

- **ID1** Kafka id: Use a producer-assigned event id header (Debezium `id`, CloudEvents `id`) or `topic-partition-offset` (stable for one record, not across a producer retry that wrote a duplicate).
- **ID2** RabbitMQ id: Use `properties.messageId` set by the publisher (empty unless set); never `deliveryTag` (per channel, changes on redelivery).
- **ID3** SQS id: Use an app event id, the SNS `MessageId` (SNS-fed, AW6) or `MessageDeduplicationId` (FIFO); never `ReceiptHandle` (changes per receive).
- **ID4** BullMQ id: Use a business key; `job.id` only when it is a custom stable `jobId` (BQ4); never the auto id.
- **ID5** NATS id: Use the publisher's `Nats-Msg-Id` or the stream sequence; never the consumer delivery sequence.
- **ID6** Redis Streams id: The entry id (stable) or the producer's `IDMP` id.
- **ID7** Pub/Sub id: `message.id` (service retries reuse it; a client publish retry makes a new one: add an app id attribute); never `ackId`.
- **ID8** Celery id: A business key from the arguments; `task_id` is stable per invocation, a re-`delay()` is a new id.
- **ID9** Sidekiq id: A business key; `jid` changes per `perform_async`.
