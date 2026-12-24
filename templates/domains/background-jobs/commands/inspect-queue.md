---
description: "Use when asked whether a queue is healthy, why jobs are stuck, late, failing or run twice, or to audit or review background jobs and workers. Reads the live queue if it can, else the code. Changes nothing."
allowed-tools: [Read, Write, Grep, Glob, Bash]
---

# /inspect-queue [queue] [--dlq]

Two looks: the queue as it is now, and the code that feeds and empties it. Only reads: never retry, delete, acknowledge or claim a message. `--dlq` shows the first failed jobs, with personal data and secrets masked.

## The live queue

Find the broker and its settings in the code, and use a connection you were given. Cannot reach it: `UNREACHABLE (<error>)`, never "healthy".

| Broker | Read with |
|---|---|
| BullMQ | `getJobCounts()`, the oldest with `getJobs(['waiting'], 0, 0, true)`, `getJobs(['failed'], 0, 5)`; workers with `getWorkers()` |
| SQS | `aws sqs get-queue-attributes` for waiting, in flight, delayed and the redrive policy. The age of the oldest message is a CloudWatch metric, not an attribute. Do not receive messages: that hides them and counts a try |
| Redis Streams | `XINFO GROUPS` (lag, pending), `XPENDING <stream> <group>` |
| Kafka | `kafka-consumer-groups.sh --describe --group <g>` |
| Sidekiq, Celery, RabbitMQ | the library's statistics API, `inspect active` / `reserved`, `rabbitmqctl list_queues` |

Take two readings a minute apart: one number says nothing about direction. Judge by age against what users were promised, not by count.

| What you see | Likely cause |
|---|---|
| waiting and age rise, some done | too few workers, or a rush: compare in and out per minute |
| age rises, none done, workers full | one long job holds them; find it |
| age rises, no workers | dead worker, wrong queue name or prefix, paused |
| many retries, few done | a service down, or bad data tried again and again: read the errors |
| failed grows after a deploy | payload shape changed |
| in flight never ends | lock or visibility shorter than the work, or a crashed worker |

## The code

Do this when asked to audit, when the broker is out of reach, or to prove a cause.

1. List every producer, relay, worker, schedule and queue setting, each producer beside its worker. One with no partner is a finding.
2. Read those files whole, freely, first; note everything wrong, of any kind, with `path:line`.
3. Then put every question of `.claude/lenses/background-jobs-review.md` to each job in turn.
4. Refute: a unique index, a state check in the service, a shared default for tries, the provider's own key. Quote it, or keep the note as `Unconfirmed`.

## Report

```
## /inspect-queue: <HEALTHY | WATCH | ALERT | UNREACHABLE | CODE ONLY>   <broker> · read at <time>, <time>
| Queue | Waiting | Oldest | Running / slots | Failed | In / out per minute | State |
<queue>: <what it means, for whom>. Next: <one step>
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <job>  <what goes wrong, when>. Fix: <in the project's own helper>. Verify: <test>
Unconfirmed: <path:line>  <open link> · <what settles it>
```

Every number comes from a call you made. Every finding has its own line. Offer the replay of failed jobs as a step for a person: after the cause is fixed, a few first.
