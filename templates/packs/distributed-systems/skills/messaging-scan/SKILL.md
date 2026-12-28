---
name: messaging-scan
description: "Finds queue consumers and producers that lose a message, process it twice, out of order or for ever: ack order, duplicates, dead letters, locks, broker settings. Not a write next to a publish (dual-write-scan) or outside calls (retry-deadline-scan)."
kind: skill
pack: distributed-systems
allowed-tools: [Read, Grep, Glob, Bash]
---

# messaging-scan

Every broker here delivers at least once. Read-only: never connect to a broker that is not a scratch container, never print a message body or a credential.

A finding needs a **deployed** process, a harmful event that can really happen at the installed version (search the library in [`broker-semantics.md`](../../../../snippets/broker-semantics.md)), and no control elsewhere: a unique index, a state guard in the `WHERE`, a base class, a policy in the module's registration. A comment that says "idempotent" is a pointer to check. A managed broker setting that is not in the repository is `UNREAD`.

## Run it

`bash <this skill's folder>/scripts/messaging-scan.sh [root ...]` from the repository root: Node and all broker config. JVM, Python, Go, .NET, Ruby, PHP or Pub/Sub code: also `scripts/messaging-stacks.sh`, and read [stacks.md](stacks.md) for that stack's defaults. `python3 scripts/ds-inventory.py` lists each producer and consumer with its attempts, backoff and event-type gaps. After a fix, `scripts/loss-trade-check.sh <commit it started from>` shows a change that trades a duplicate for a lost message. `NOT-RUN`: not looked at.

Without Bash, or on about 40 files or fewer: read every consumer, what it calls, its producer and the broker config whole.

**For each consumer, answer:** what acknowledges the message, and is every effect finished before that line? Which id is stored, and is it the same on redelivery? When it always fails, how many tries, how far apart, where does it end up, who sees it? Does order matter to what it writes, and what keeps it? How long can the work run against the lock, visibility or poll limit, and does losing the lock stop the work?

## Classes

- **§1 Acknowledged before the effect** (high; BLOCKER on orders, stock, money, customer messages): auto-commit or auto-ack with work in flight; `ack`, `commitOffsets` or `DeleteMessage` above the effect; a handler that returns before its promise settles (`forEach(async`, a missing `await`); a batch resolved before its items. Safe: a loss somebody chose in writing.
- **§2 The second delivery repeats the effect** (high; BLOCKER as §1): no stored id, or one that changes: the broker's own job id, delivery tag, receipt handle, an SQS id behind SNS, a `new id` made in the consumer. One key shared by two different effects drops the second. BullMQ runs a stalled job again even at `attempts: 1`, and frees a `jobId` once the job is removed. Safe: a business key or the producer's event id, reserved in the effect's own transaction (`dual-write-scan` §4), or an effect that is naturally the same twice.
- **§3 Poison and dead letters** (high; BLOCKER when it blocks a partition): no attempt limit, requeue on every failure (amqplib `nack` requeues by default), a `catch` that logs and returns so the message counts as done, failed jobs deleted, no dead-letter queue or one nobody watches, one bad item failing a whole batch, a permanent error retried, a custom backoff name with no strategy registered.
- **§4 Order lost** (high when a late event overwrites a newer state): no key or a different key per event type, two producers with different partitioners, concurrency above 1 with a state overwrite, a retry topic that lets later events pass. Safe: writes where order does not matter, or a version guard on the write.
- **§5 Rebalance** (medium): a long batch with no heartbeat, no stop when the partition is revoked, a run longer than the session or poll limit.
- **§6 The lock is shorter than the work** (high when the effect is not safe twice): BullMQ `lockDuration`, SQS visibility, JetStream `AckWait`, RabbitMQ consumer timeout against the worst run: each outside call's timeout times its attempts. CPU work that blocks the renewal, `skipLockRenewal`, a job timeout that rejects but does not stop the work. Bounds: `THR-DS-CONSUMER-TIMING`.
- **§7 The producer loses it** (high): `add`, `send` or `publish` not awaited or its error swallowed, no publisher confirms, `acks: 0` or `1`, a race with a timer that reports failure while the message still lands, an unroutable message dropped silently.
- **§8 The broker drops it** (high): an eviction policy other than `noeviction` under a queue, a stream trimmed below its unread entries, a TTL or length limit with no dead-letter exchange, a dead-letter queue kept for less time than its source.
- **§9 No limit on what is in flight** (medium): no prefetch, a stream read with no count, a buffer in memory between fetch and work.
- **§10 The broker forgets it** (high): Redis with no append-only file, one in-sync replica, unclean leader election, a non-durable queue or message, a mirror policy the installed version ignores.
- **§11 A setting the installed version ignores or removed** (by effect): BullMQ 6 repeat options, `QueueScheduler` after 2, old exactly-once names on Streams 4.

**Routed:** commit against publish, outbox and inbox `dual-write-scan`; retry of outside calls `retry-deadline-scan`; payload shape `event-contract-scan`; jobs inside one process backend `job-lifecycle-scan`; secrets in payloads security.

## Proof

A recipe per class: search `V291` to `V299` in [`proof-oracles.md`](../../../../snippets/proof-oracles.md). A real broker in a container, or the library's in-memory one that keeps acks; never a mocked client. With no run, two lines of code that show both ends are enough; otherwise *unconfirmed* with that test named. Known false alarms: [`precedents/distributed.md`](../../../../snippets/precedents/distributed.md).

A fix never trades a duplicate for a loss: moving the ack up, `attempts: 1` or a wider catch is not a fix.

## Output

One line per finding, then one line per class, all eleven, so "none" and "not looked at" never read the same:

```
src/consumers/order.ts:31 [report-with-fix] BLOCKER §1: the offset is resolved at :31, the charge runs at :34; a crash between them loses the order.
  Fix: resolve after the charge. Proof: V291, fails today.
Class coverage: §1 checked (4 hits, 1 finding) · §5 N/A (no Kafka) · §10 UNREAD (managed Redis) · §11 not run (<why>)
```

`[report-flagged]` instead, when one link is unproven: name it. A high finding is confirmed by a reader who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, a second pass and `self-verified`.
