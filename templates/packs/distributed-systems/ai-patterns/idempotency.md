---
name: idempotency
description: "Pattern: Idempotency"
kind: ai-pattern
pack: distributed-systems
---

# Pattern: Idempotency

> **Hard rule:** anything a retry can run twice saves a key **in the same transaction as its effect**, and gives the first answer again. A key made by the server on each request, a key saved with no answer, or a list in memory is not this.

**Use it** for payments, orders, webhooks, message consumers, saga steps and their undos. **Not needed** for reads. A `PUT` or `DELETE` leaves the same state when repeated; a second `DELETE` may answer 404.

## Dedup by event id, within the business write

```ts
async function onPaymentCaptured(e) {
  await db.transaction(async (tx) => {
    const isNew = await tx.query(
      `INSERT INTO processed_events (consumer, event_id) VALUES ('credit-wallet', $1) ON CONFLICT DO NOTHING RETURNING 1`,
      [e.id]);                                   // the publisher's id, the same on every delivery
    if (!isNew.length) return;                   // done before
    await tx.wallets.credit(e.accountId, e.amount);
  });                                            // both, or neither; then ack
}
```

- **Saved apart** from the effect (its own commit, or Redis beside SQL): a crash between them loses the effect, or does it twice.
- **The id must be stable:** a business id or the publisher's. Never the broker's delivery or job id (`broker-semantics.md` rows ID1 to ID9).
- **Name the consumer in the key:** two different effects of one event need two rows.
- **Keep the rows** as long as broker retention, dead-letter retention and the replay window together.
- **An effect outside your database** cannot join the transaction: send the provider a key made from the same id, kept before the call.

## Idempotency keys (client-supplied)

`Idempotency-Key: <uuid>`, one per action, the same on every retry. Table `idempotency_records`: caller and key (unique), hash of the body, status, answer, expiry (a day or two; money longer).

1. Insert the key as `PENDING`. The unique constraint decides who runs.
2. It was there: finished with the same body → the saved answer; still running → 409; another body → 422. A required key is missing → 400. (IETF draft `idempotency-key-header-07`.)
3. Do the work, and save the answer in the same transaction.
4. A crash leaves `PENDING`: after its limit, look at what really happened before running again.

## Better: an operation that can be repeated

- Set a value; do not add to it.
- Insert or update, on a natural unique key.
- `UPDATE orders SET status = 'paid' WHERE id = $1 AND status = 'pending'`: 0 rows means it was done.

Count replays, and log the key.

## Detectors

No reserve, or an unstable id: `messaging-scan` § 2 (`V292`). A reserve not saved with its effect: `dual-write-scan` § 4 (`V303`). Money, stock and credit: security `logic-race-scan` § 4.

## Forbidden

- Check if it exists, then create: two copies both pass (the classic race).
- A retry of a write with no key.
- One key accepted with a different body.
- Rows kept forever, or removed before a replay can no longer come.
