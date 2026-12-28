---
name: dlq-replay
description: "Replays a dead-letter queue or failed set once its cause is fixed: lists it, replays one message, checks the effect, then the rest slowly, then counts. SQS, BullMQ, Kafka, RabbitMQ, Sidekiq, Pub/Sub. Not for reading depth (/audit-distributed-tx)."
kind: skill
pack: distributed-systems
allowed-tools: [Read, Write, Grep, Glob, Bash]
---

# dlq-replay

A replay is a **write to a live broker**: every effect in those messages runs again. List first, replay one, check it, then the rest slowly, then count.

## Stop when

- **The user did not name the target** (`--target=<broker>=<endpoint>`, `--profile=<profile>@<region>`), or the identity you read is not that one. Never a default profile, context or URL. The first line of every block that may run a cloud or cluster tool:
  `SCAN=$(mktemp -d "${TMPDIR:-/tmp}/dlq.XXXXXX"); export KUBECONFIG="$SCAN/empty-kubeconfig"; : > "$KUBECONFIG"`
  Before any write, print who you are (`aws sts get-caller-identity --profile <p>`, the cluster name, Redis `INFO server`).
- **The fix is not shown running:** its commit, and the version the consumer reports. A replay before the fix refills the queue.
- **The handler is not shown safe twice:** a reserve on a stable id, in the effect's transaction, cited at `path:line`, and the replay path keeps **that** id. Several paths change the broker's own id (table). No such reserve is a `messaging-scan` § 2 finding to fix first.
- **An order key would be lost** (Kafka key, FIFO `MessageGroupId`, Pub/Sub ordering key).
- It is peak traffic, or the messages are older than the retention rules allow.
- The one-message sample has not passed.

## 1. List, moving nothing

Per message: id, the business id the consumer keys on, first failure, attempts, reason, order key, headers. Group by cause. Another cause is not replayed under this fix.

| Broker | List | Replay |
|---|---|---|
| **SQS** (not fed by Lambda or SNS) | `aws sqs get-queue-attributes --profile <p> --region <r> --queue-url <dlq> --attribute-names All`; `aws sqs list-message-move-tasks --profile <p> --source-arn <arn>`. A `receive-message` hides the message and raises its count: short `--visibility-timeout`, no delete | `aws sqs start-message-move-task --source-arn <arn> [--destination-arn <arn>] --max-number-of-messages-per-second <n>`, up to 500/s, stopped with `cancel-message-move-task`. **Each message gets a new `MessageId`**, and its retention starts again. FIFO to FIFO only. No filter |
| **BullMQ** failed set | `queue.getJobCounts('failed')`, `queue.getFailed(0, 9)`, read-only script | one: `job.retry('failed')`; all: `queue.retryJobs({ state: 'failed', count, timestamp })`. Id and data stay |
| **Kafka** dead-letter topic (never `__consumer_offsets`) | `kcat -b <b> -C -t <dlt> -o beginning -e -f '%k %o %h\n'` | a one-off consumer that produces to the source topic **with key and headers**, and commits only after the produce is acknowledged |
| **RabbitMQ** | `rabbitmqctl list_queues name type messages_unacknowledged consumers arguments` | a shovel back to the source, or the loop. Check on the sample that the properties arrive |
| **Sidekiq** dead set | `Sidekiq::DeadSet.new.size`, `.select { … }` | `.select { _1.display_class == '<Worker>' }.each(&:retry)` |
| **Pub/Sub** | `gcloud pubsub subscriptions pull <sub> --limit=10`, **no** `--auto-ack` | publish again with the attributes: a **new `message.id`** |
| **NATS JetStream** (no DLQ) | `nats consumer info <stream> <consumer>`, the max-deliveries advisory | publish the sequence again with its `Nats-Msg-Id`; past the duplicate window it counts as new |
| **Redis Streams** | `XPENDING`, `XINFO GROUPS` | `XAUTOCLAIM` keeps the entry id; from a dead-letter stream, `XADD` with the original id as a field |
| **Celery** | the queue's dead-letter exchange, or failed results | send again with the business key in the arguments: a new `task_id` |
| **SNS, EventBridge, Lambda** | their SQS queue, as above | the loop |

Which id is stable per broker: `broker-semantics.md` rows ID1 to ID9.

## 2. Replay one

By the same path as the rest. The effect ran **once**. Send that same message a second time: still once. Key and headers arrived as they left. If not, stop.

## 3. Replay the rest, slowly

Use the native way. Otherwise the loop, per message: receive; send with body, headers, business id, order key (and a FIFO deduplication id made from the original id, never random); **delete only after the target accepted it**; wait. Start near 10 a second. Within one key keep the original order, and leave a key alone while its live traffic still fails.

If handler errors or p95 rise, stop (cancel the move task).

## 4. Verify

Each line is measured, as [`postcondition-check.md`](../../../../snippets/postcondition-check.md) says, and reads `PASS`, `FAIL` or `NOT RUN (<why>)`:

- **Depth:** before minus after equals the number replayed, and the target drained.
- **Doubled effects:** business ids of the set with more than one effect (`… GROUP BY <business_id> HAVING count(*) > 1`): 0.
- **Out of order:** keys whose effects landed in another order: 0.

## Output

Also written to `ai/audits/dlq-replay-<handler>-<date>.md`, with who ran it and when:

```
## /dlq-replay: <handler or topic>
Target: <broker, version, endpoint, account from the identity read>    Path: <native command | loop>, <n>/s
Fix: <commit>, running in <version>    Stable id: <field> (<file:line>), kept by this path: yes
Before: <N> messages, oldest <age>; causes: <cause: count>
Sample: <id>, effects after one replay 1, after a second 1; key and headers kept
Replayed: <N> from <time> to <time>; came back: <M> (<cause>)
Verify: depth <N> → <K> PASS · doubled effects 0 PASS · out of order 0 PASS
Left: <K>, <causes>
```
