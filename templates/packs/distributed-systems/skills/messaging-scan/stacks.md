# messaging-scan: what other stacks do by default

Read the part for the stack you found, then run `scripts/messaging-stacks.sh`. Each hit is a candidate. Node is in the main page.

**Spring Kafka, Spring AMQP, Kafka clients.** Read `ack-mode` first: with a manual mode, where is `acknowledge()` against the last effect?
A poll loop that hands records to a pool commits work that is not done. Is there a `DeadLetterPublishingRecoverer`? Without one, a
record is logged and skipped after the retries. A send whose future nobody reads is a lost send. Kafka and a database in "one
transaction" are two commits. Quiet: `AckMode.RECORD` with the work in the listener.

**Celery.** The default acks on receipt: a worker killed mid-task loses it. `acks_late` needs a task that is safe twice, and
`task_reject_on_worker_lost` for a killed process. On Redis or SQS an `eta` or `countdown` longer than `visibility_timeout` runs the task again and again.
`autoretry_for=(Exception,)` retries permanent errors. The task id changes when a producer sends again.

**pika, boto3, confluent-kafka, Redis Streams in Python.** `auto_ack=True` loses on a crash; `basic_nack` requeues by default. Delete an
SQS message after the work. `enable.auto.offset.store` marks a record as done when it is read. `XREADGROUP` with no `count` takes everything;
pending entries need a claim loop.

**Go.** kafka-go `ReadMessage` with a group commits at read; use `FetchMessage` and commit after. sarama `MarkMessage` belongs after the work.
JetStream: `Nak()` with no delay loops at once, `MaxDeliver` is endless by default, `AckWait` is 30 s, `InProgress()` extends it. Watermill needs `Retry` and
`PoisonQueue` added. kafka-go's default balancer ignores the key.

**.NET.** Confluent.Kafka stores the offset at read unless `EnableAutoOffsetStore = false`. MassTransit: no retry unless configured, `r.Immediate(n)` waits
not at all, the in-memory outbox is lost with the process, `DiscardFaultedMessages` deletes the evidence. Quiet: the EF outbox with an inbox state.

**Ruby.** Open-source Sidekiq loses the jobs in progress when the process is killed (`super_fetch!` is Pro). `retry: false` or `dead: false` drops a
failure. A job enqueued inside a transaction can run before the commit.

**Laravel.** `retry_after` must be longer than the job's `$timeout` and the worker's `--timeout`, or two workers run one job. `tries = 0` is endless.

**Pub/Sub.** Ack as the last statement. The library extends the deadline up to a maximum: compare it with the run. Exactly-once delivery needs
`ackWithResponse` and still allows a second delivery after an expired ack.

**Python, Go and .NET clients share librdkafka**, whose default partitioner differs from Java's: two producers on one topic send the same key to different
partitions (§4). Set `partitioner=murmur2_random` on both.
