---
description: "Inspects a queue: is it healthy, why are jobs stuck, late, failing or run twice; or audits background jobs and workers in the code. Reads the live queue if it can. Changes nothing."
allowed-tools: [Read, Write, Grep, Glob, Bash]
---

# /inspect-queue [queue] [--dlq]

The queue as it is now, and the code that feeds and empties it. Only reads: never retry, delete, acknowledge or claim a message. `--dlq` shows the first failed jobs, with personal data and secrets masked.

## The live queue

Use a connection you were given. Cannot reach it: `UNREACHABLE (<error>)`, never "healthy".

- **BullMQ**: `getJobCounts()`, the oldest with `getJobs(['waiting'], 0, 0, true)`, `getJobs(['failed'], 0, 5)`, `getWorkers()`.
- **SQS**: `aws sqs get-queue-attributes`. The age of the oldest message is a CloudWatch metric, not an attribute. Receiving messages hides them and counts a try: do not.
- **Redis Streams**: `XINFO GROUPS`, `XPENDING <stream> <group>`. **Kafka**: `kafka-consumer-groups.sh --describe --group <g>`.
- **Sidekiq, Celery, RabbitMQ**: the statistics API, `inspect active` / `reserved`, `rabbitmqctl list_queues`.

Two readings a minute apart: one number says nothing about direction. Judge by age against what users were promised, not by count.

| What you see | Likely cause |
|---|---|
| waiting and age rise, some done | too few workers, or a rush |
| age rises, none done, workers full | one long job holds them |
| age rises, no workers | dead worker, wrong queue name or prefix, paused |
| many retries, few done | a service down, or bad data tried again and again |
| failed grows after a deploy | payload shape changed |
| in flight never ends | lock or visibility shorter than the work, or a crashed worker |

## The code

When asked to audit, when the broker is out of reach, or to prove a cause: list every producer, relay, worker, schedule and queue setting, each producer beside its worker; one with no partner is a finding. Put `.claude/lenses/background-jobs-review.md` to each job. What refutes: a unique index, a state check in the service, a shared default for tries, the provider's own key. In doubt: `Unconfirmed`.

## Report

```
## /inspect-queue: <HEALTHY | WATCH | ALERT | UNREACHABLE | CODE ONLY>   <broker> · read at <time>, <time>
| Queue | Waiting | Oldest | Running / slots | Failed | In / out per minute | State |
<queue>: <what it means, for whom>. Next: <one step>
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <job>  <what goes wrong, when>. Fix: <in the project's own helper>. Verify: <test>
Unconfirmed: <path:line>  <open link> · <what settles it>
```

Every number comes from a call you made; every finding has its own line. Replaying failed jobs is a step for a person: after the cause is fixed, a few first.
