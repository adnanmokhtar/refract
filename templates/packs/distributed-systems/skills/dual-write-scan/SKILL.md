---
name: dual-write-scan
description: "Use when asked to check events published next to a database write, an outbox, inbox or CDC feed, or why an event is missing, phantom or skipped: commit and publish order, relay, inbox, cursors."
kind: skill
pack: distributed-systems
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: dual-write-scan

A database and a broker cannot commit together. Find the place where a crash leaves one without the other, and the outbox, inbox
or cursor that was built to stop that and does not. Read-only.

## Run it

`bash <this skill's folder>/scripts/dual-write-scan.sh [root ...]` from the repository root: hits under one heading per class. A `NOT-RUN`
line means that class was not looked at.

Without Bash, or on about 40 files or fewer: read every use case that writes and then tells somebody, the outbox writer, the relay and the
consumers' reserve code whole.

## First, settle the outbox writer once

Open the function that writes the outbox row. Does it use the caller's transaction handle, or its own connection or a fresh
entity manager? The answer decides every place that calls it. Then list who does **not** use it.

A hit is a finding when a deployed process runs it, a crash or a rollback at that line really splits the two, and nothing repairs
it. Look for a sweeper that finds and republishes the missing rows, a consumer that reads the database again, a transaction started by a decorator
or the caller. An event nobody acts on (a cache hint, a live-screen nudge) is a note, not a finding.

## The classes

**§1 Commit, then publish** (high; BLOCKER for orders, stock, money). The row is saved, the process dies, the event never goes out. An after-commit hook,
`afterCommit`, `@TransactionalEventListener` or a job added after the transaction only stops the phantom: the loss window stays. An
in-process event bus is not durable. MassTransit: a publish after the last `SaveChanges` never leaves its outbox. Safe: the event row in the same transaction.

**§2 Publish, then commit** (high). A broker send, a job, an email or a webhook inside the transaction callback: a rollback leaves an event about something that did not
happen, and a fast consumer reads the row before it exists. Also a write through the outer handle inside a transaction.

**§3 The relay** (high). No order or an order by a clock; two relays on the same rows with no `SKIP LOCKED` or lease; rows marked sent
before the broker confirms; a failed row that blocks or is skipped for good; locks held across the send; a lease `extend()` whose
`false` is ignored; no cleanup, so the table grows; a table that nothing reads. Sent twice is fine, lost is not: consumers must be safe twice (`messaging-scan` §2).

**§4 The inbox is not atomic** (high; BLOCKER as §1). The reserve and the effect must commit together. Bad: a Redis `SET NX` beside a SQL
effect (a crash between them drops the event for good), read-then-insert with no unique key, the reserve after the effect, the reserve in its own
transaction, reserved rows deleted sooner than a message can come back (`THR-DS-DEDUPE-WINDOW`; include a replay from the dead-letter queue).
Safe: `INSERT ... ON CONFLICT DO NOTHING` first in the effect's transaction, and stop when it inserted nothing.

**§5 Change data capture** (high when a consumer rebuilds state). A connector that drops updates or deletes, the key overridden so order is lost, a null tombstone the
consumer cannot read, a snapshot that sends old rows again as new, a slot nobody watches filling the disk.

**§6 A cursor that skips rows** (high). `id > last`, `created_at > last` or `updated_at >= last` while several writers commit: a row with a lower number or
time can commit later, and the cursor is already past it. The same happens when a job sums rows in one statement and marks
"everything up to now" in another. Safe: one serial writer, a lag plus a rescan, claiming the exact rows (`UPDATE ... RETURNING`), or `pg_snapshot_xmin`.

## Not graded here

The consumer's ack and retries: `messaging-scan`. Retried calls to a provider: `retry-deadline-scan`. A transaction held across a slow call: database
`transaction-scan`. Money balances: security `logic-race-scan`. List them as routed.

## Prove it

Real database, a broker that can be stopped. Throw between the two steps and count both sides (§1, §2); two relays on the same rows, and a
broker that refuses (§3); a throw between reserve and effect, then deliver again: the effect must happen once (§4); two transactions where the lower number commits
last, with a poll between them (§6). Recipes: search `V300` to `V303` in [`proof-oracles.md`](../../../../snippets/proof-oracles.md).
Two cited lines, the commit and the publish with nothing between them, are proof for §1 and §2. Otherwise *unconfirmed* with the test named. Known false alarms:
[`precedents/distributed.md`](../../../../snippets/precedents/distributed.md); broker facts: [`broker-semantics.md`](../../../../snippets/broker-semantics.md).

The fix uses the project's own outbox writer when it has one. A `try/catch` around the publish, a retry in memory or a swap of the two lines is not a fix.

## Output

One line per finding, then one line per class, all six:

```
src/orders/place.ts:40 [report-with-fix] BLOCKER §1: committed at :36, published at :40; a crash between them loses OrderPlaced and nothing republishes it.
  Fix: outbox.add(tx, event) at :35 (src/outbox/writer.ts:12). Proof: V300, fails today.
Outbox writer: src/outbox/writer.ts:12, uses the caller's transaction (yes)
Class coverage: §1 checked (6 hits, 2 findings) · §5 N/A (no CDC) · §6 not run (<why>)
```

`[report-with-fix]`: both lines and the event are shown. `[report-flagged]`: one link is unproven, and the line names it. A high finding is confirmed by a
reader who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, take a second pass and mark it `self-verified`.
