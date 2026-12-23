---
name: outbox
description: "Pattern: Transactional Outbox"
kind: ai-pattern
pack: distributed-systems
---

# Pattern: Transactional Outbox

> **Hard rule:** the change and its event are saved in **one transaction**; a relay sends the event afterwards, at least once, and consumers are safe twice. Publishing after the commit from the request, or writing to two stores, loses events when the process dies between.

**Use it** when something else must hear about a change. **Not needed** when the reader can read the same database, or when a lost event costs nothing.

## Shape

```ts
await db.transaction(async (tx) => {
  await tx.orders.insert(order);
  await tx.outbox.insert({ aggregateId: order.id, topic: 'order.placed.v1', payload: { orderId: order.id } });
});                                                         // the same tx, passed in; never a second connection
```

The relay, in three separate steps:

```sql
-- 1. claim, and commit. The lease lets another relay take over from a dead one.
UPDATE outbox SET claimed_at = now(), claimed_by = :me WHERE id IN (
  SELECT id FROM outbox WHERE published_at IS NULL AND (claimed_at IS NULL OR claimed_at < now() - :lease)
  ORDER BY id LIMIT :n FOR UPDATE SKIP LOCKED) RETURNING *;
-- 2. publish in id order, outside any transaction, and wait for the broker's confirm
-- 3. only then:
UPDATE outbox SET published_at = now() WHERE id = :id AND claimed_by = :me;
```

A crash between 2 and 3 sends it again: that is right, and why consumers dedupe (`idempotency.md` § Dedup by event id, within the business write).

- **Table:** `id`, `aggregate_id`, `topic`, `payload`, `created_at`, `published_at`, `claimed_at`, `claimed_by`, `attempts`, `last_error`; an index on the unsent rows.
- **Order.** Several relays, or one that publishes in parallel, mix up the events of one thing. If order matters: one relay per key, the aggregate id as message key, or a version the consumer checks.
- **A cursor skips rows.** `WHERE id > :last` misses a row with a lower id that commits later. Use a sent mark, or stay behind by more than the longest transaction, or read the log (change data capture).
- **A row that always fails** has a limit on tries, then is set aside with an alert, and does not hold up the rest.
- **Clean up** sent rows after some days; keep failed ones. Wait a little when there is nothing to send. Alert on the age of the oldest unsent row.

Change data capture (Debezium) sends from the database log with no polling, and costs more to run.

## Detectors

`dual-write-scan`: § 1 publish after commit (`V300`), § 3 the relay (`V301`), § 6 the cursor (`V301`). Publishing inside the transaction, or a claim without `SKIP LOCKED`: database `transaction-scan` § 1, § 5.

## Forbidden

- Marking a row sent before the broker confirmed it.
- Holding the claim's locks or transaction while publishing.
- An outbox write on another connection than the change.
- A table that is never cleaned.

Where two stores are still written side by side: `reconciliation.md`.
