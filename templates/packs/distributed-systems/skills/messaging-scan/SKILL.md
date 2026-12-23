---
name: messaging-scan
description: "Use when asked to check queue consumers and producers, or why a message was lost, processed twice, out of order or stuck: ack order, duplicate handling, dead letters, ordering, locks, broker settings."
kind: skill
pack: distributed-systems
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: messaging-scan

Every broker here delivers at least once. Find the consumer that loses a message, does its work twice, does it in the wrong
order or never gives up, and the producer or broker setting that causes it. Read-only: never connect to a broker that is not a
scratch container, never print a message body or a credential.

## Run it

`bash <this skill's folder>/scripts/messaging-scan.sh [root ...]` from the repository root: Node and all broker config.
JVM, Python, Go, .NET, Ruby, PHP or Pub/Sub code: also `scripts/messaging-stacks.sh`, and read [stacks.md](stacks.md) for that stack's
defaults. `python3 scripts/ds-inventory.py` lists each producer and consumer with its attempts, backoff and event-type gaps. After a fix, `scripts/loss-trade-check.sh <commit it started from>` shows a change that trades a duplicate for a lost message.
A `NOT-RUN` line means that class was not looked at.

Without Bash, or on about 40 files or fewer: read every consumer, its producer and the broker config whole, and answer below.

## For each consumer, answer

1. What acknowledges the message, and is every effect finished before that line?
2. What happens on the second delivery of the same event? Which id is stored, and is it the same id on redelivery?
3. What happens when it always fails: how many tries, how far apart, where does it end up, who sees it?
4. Does order matter to what it writes, and what keeps the order from producer to write?
5. How long can the work run against the lock, visibility or poll limit, and does losing the lock stop the work?

A hit is a finding when a deployed process runs the code, the harmful event can really happen at the installed version (search the
library in [`broker-semantics.md`](../../../../snippets/broker-semantics.md)), and nothing elsewhere controls it: a unique index, a
state guard in the `WHERE`, a base class, a policy in the module's registration. Read the whole consumer and what it calls. A
comment that says "idempotent" is a pointer to check, not a control. A managed broker setting that is not in the repository is `UNREAD`.

## The classes

**§1 Acknowledged before the effect** (high; BLOCKER on orders, stock, money, customer messages). Auto-commit or auto-ack with work
still in flight, `ack`, `commitOffsets` or `DeleteMessage` above the effect, a handler that returns before its promise settles
(`forEach(async`, a missing `await`), a finished batch resolved before its items. Safe: awaited effect, then ack; a loss somebody chose in writing.

**§2 The second delivery repeats the effect** (high; BLOCKER as §1). No stored id at all, or an id that changes: the broker's own job id,
delivery tag, receipt handle, an SQS id behind SNS, a `new id` made in the consumer. One key shared by two different effects drops the
second. BullMQ runs a stalled job again even at `attempts: 1`, and frees a `jobId` once the job is removed. Safe: a business key or the
producer's event id, reserved in the same transaction as the effect (`dual-write-scan` §4), or an effect that is naturally the same twice.

**§3 Poison and dead letters** (high; BLOCKER when it blocks a partition). No attempt limit, requeue on every failure
(amqplib `nack` requeues by default), a `catch` that logs and returns so the message counts as done, failed jobs deleted on failure, no dead-letter queue or one
nobody watches, one bad item failing a whole batch, a permanent error retried like a passing one, a custom backoff name with no strategy registered.
Safe: bounded tries with growing waits, then a parked message with its reason and an alert.

**§4 Order lost** (high when a late event overwrites a newer state). No key or a different key per event type, two producers with different
partitioners, concurrency above 1 or several workers with a state overwrite, a retry topic that lets later events pass. Safe: writes where order
does not matter, or a version guard on the write.

**§5 Rebalance** (medium). A long batch with no heartbeat, no stop when the partition is revoked, a run longer than the session or poll limit.

**§6 The lock is shorter than the work** (high when the effect is not safe twice). BullMQ `lockDuration`, SQS visibility, JetStream `AckWait`, RabbitMQ consumer
timeout against the worst run: each outside call's timeout times its attempts. CPU work that blocks the renewal, `skipLockRenewal`, a job
timeout that rejects but does not stop the work. Bounds: `THR-DS-CONSUMER-TIMING`.

**§7 The producer loses it** (high). `add`, `send` or `publish` not awaited or its error swallowed, no publisher confirms, `acks: 0` or `1`, a race with a
timer that reports failure while the message still lands, an unroutable message dropped silently.

**§8 The broker drops it** (high). An eviction policy other than `noeviction` under a queue, a stream trimmed below its unread entries, a
TTL or length limit with no dead-letter exchange, a dead-letter queue kept for less time than its source.

**§9 No limit on what is in flight** (medium). No prefetch, a stream read with no count, a buffer in memory between fetch and work.

**§10 The broker forgets it** (high). Redis with no append-only file, one in-sync replica, unclean leader election, a non-durable queue or message, a mirror
policy the installed version ignores.

**§11 A setting the installed version ignores or removed** (by effect). BullMQ 6 repeat options, `QueueScheduler` after 2, old exactly-once names on Streams 4.

## Not graded here

Commit against publish, outbox and inbox: `dual-write-scan`. Retry of outside calls: `retry-deadline-scan`. Payload shape:
`event-contract-scan`. Jobs inside one process: backend `job-lifecycle-scan`. Secrets in payloads: security. List them as routed.

## Prove it

Use a real broker in a container or the library's in-memory one that keeps acks, never a mocked client: kill the worker between
effect and ack (§1), deliver twice (§2: one effect), feed one poison message (§3: later ones still run), swap two versions (§4), run
past the lock (§6), kill the broker (§7, §10). Recipes: search `V291` to `V299` in
[`proof-oracles.md`](../../../../snippets/proof-oracles.md). With no run, two lines of code that show both ends are enough; otherwise it is *unconfirmed* with that test named.
Known false alarms: [`precedents/distributed.md`](../../../../snippets/precedents/distributed.md).

A fix never trades a duplicate for a loss: moving the ack up, `attempts: 1` or a wider catch is not a fix.

## Output

One line per finding, then one line per class, all eleven, so "none" and "not looked at" never read the same:

```
src/consumers/order.ts:31 [report-with-fix] BLOCKER §1: the offset is resolved at :31, the charge runs at :34; a crash between them loses the order.
  Fix: resolve after the charge. Proof: V291, fails today.
Class coverage: §1 checked (4 hits, 1 finding) · §5 N/A (no Kafka) · §10 UNREAD (managed Redis) · §11 not run (<why>)
```

`[report-with-fix]`: path, event and effect are shown. `[report-flagged]`: one link is unproven, and the line names it. A high finding is
confirmed by a reader who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, take a second pass and mark it `self-verified`.
