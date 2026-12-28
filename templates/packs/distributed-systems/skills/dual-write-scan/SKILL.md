---
name: dual-write-scan
description: "Finds a database write and its event that can part after a crash: publish next to a commit, outbox relays, inboxes, CDC, cursors that skip rows. For a missing, phantom or skipped event. Not acks or retries of a consumer (messaging-scan)."
kind: skill
pack: distributed-systems
allowed-tools: [Read, Grep, Glob, Bash]
---

# dual-write-scan

A database and a broker cannot commit together. Find where a crash leaves one without the other, and the outbox, inbox or cursor built to stop that which does not. Read-only.

A finding needs a **deployed** process, a crash or rollback at that line that really splits the two, and nothing that repairs it: a sweeper that republishes the missing rows, a consumer that reads the database again, a transaction started by a decorator or the caller. An event nobody acts on (a cache hint, a live-screen nudge) is a note.

## Run it

`bash <this skill's folder>/scripts/dual-write-scan.sh [root ...]` from the repository root: hits under one heading per class. `NOT-RUN`: not looked at.

Without Bash, or on about 40 files or fewer: read every use case that writes and then tells somebody, the outbox writer, the relay and the consumers' reserve code whole.

**First, settle the outbox writer once.** Does the function that writes the row use the caller's transaction handle, or its own connection or a fresh entity manager? The answer decides every place that calls it. Then list who does **not** use it.

## Classes

- **§1 Commit, then publish** (high; BLOCKER for orders, stock, money). An after-commit hook, `afterCommit`, `@TransactionalEventListener` or a job added after the transaction only stops the phantom: the loss window stays. An in-process event bus is not durable. MassTransit: a publish after the last `SaveChanges` never leaves its outbox. Safe: the event row in the same transaction.
- **§2 Publish, then commit** (high): a send, job, email or webhook inside the transaction callback; a rollback leaves the event, and a fast consumer reads the row before it exists. Also a write through the outer handle inside a transaction.
- **§3 The relay** (high): no order or an order by a clock; two relays on the same rows with no `SKIP LOCKED` or lease; rows marked sent before the broker confirms; a failed row that blocks or is skipped for good; locks held across the send; a lease `extend()` whose `false` is ignored; no cleanup; a table that nothing reads. Sent twice is fine, lost is not.
- **§4 The inbox is not atomic** (high; BLOCKER as §1): a Redis `SET NX` beside a SQL effect (a crash between them drops the event for good), read-then-insert with no unique key, the reserve after the effect or in its own transaction, reserved rows deleted sooner than a message can come back, a dead-letter replay included (`THR-DS-DEDUPE-WINDOW`). Safe: `INSERT ... ON CONFLICT DO NOTHING` first in the effect's transaction, and stop when it inserted nothing.
- **§5 Change data capture** (high when a consumer rebuilds state): a connector that drops updates or deletes, the key overridden so order is lost, a null tombstone the consumer cannot read, a snapshot that sends old rows again as new, a slot nobody watches filling the disk.
- **§6 A cursor that skips rows** (high): `id > last`, `created_at > last` or `updated_at >= last` while several writers commit: a lower number or time can commit later. The same when a job sums rows in one statement and marks "everything up to now" in another. Safe: one serial writer, a lag plus a rescan, claiming the exact rows (`UPDATE ... RETURNING`), or `pg_snapshot_xmin`.

**Routed:** the consumer's ack and retries `messaging-scan`; retried calls to a provider `retry-deadline-scan`; a transaction held across a slow call database `transaction-scan`; money balances security `logic-race-scan`.

## Proof

A recipe per class: search `V300` to `V303` in [`proof-oracles.md`](../../../../snippets/proof-oracles.md). A real database, a broker that can be stopped, a throw between the two steps; §6 needs two transactions where the lower number commits last, with a poll between them. Two cited lines, the commit and the publish with nothing between them, are proof for §1 and §2. Otherwise *unconfirmed* with the test named. Known false alarms: [`precedents/distributed.md`](../../../../snippets/precedents/distributed.md); broker facts: [`broker-semantics.md`](../../../../snippets/broker-semantics.md).

The fix uses the project's own outbox writer. A `try/catch` around the publish, a retry in memory or a swap of the two lines is not a fix.

## Output

One line per finding, then one line per class, all six:

```
src/orders/place.ts:40 [report-with-fix] BLOCKER §1: committed at :36, published at :40; a crash between them loses OrderPlaced and nothing republishes it.
  Fix: outbox.add(tx, event) at :35 (src/outbox/writer.ts:12). Proof: V300, fails today.
Outbox writer: src/outbox/writer.ts:12, uses the caller's transaction (yes)
Class coverage: §1 checked (6 hits, 2 findings) · §5 N/A (no CDC) · §6 not run (<why>)
```

`[report-flagged]` instead, when one link is unproven: name it. A high finding is confirmed by a reader who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, a second pass and `self-verified`.
