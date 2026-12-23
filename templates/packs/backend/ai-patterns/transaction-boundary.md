---
name: transaction-boundary
kind: pattern
pack: backend
---

# Pattern: Transaction boundary

> **Hard rule:** one transaction holds all the writes that must agree, and nothing else: no outside call, no queue, no slow read.

**Not for** one statement (already atomic), reads, or work across services (outbox or saga, distributed-systems pack).

```ts
await this.db.transaction(async (tx) => {            // the service owns it; repositories join it
  const taken = await tx.execute(
    'UPDATE stock SET qty = qty - :n WHERE sku = :s AND qty >= :n', { n, s });   // guard inside the write
  if (taken.rowCount === 0) throw new OutOfStockError(s);
  await this.orders.insert(tx, order);
  await this.outbox.add(tx, orderPlaced(order));     // the message is a row; it is sent after the commit
});
await this.payments.charge(order.id);                // outside; safe to repeat
```

- Read first, open late, close soon. The framework's managed form, so any error rolls back.
- Lock rows in one fixed order (by id). Retry a deadlock (`40P01`) or a serialization failure (`40001`) from the start, two or three times.

**Pick the guard by the rule it protects:**

| Rule | Guard |
|---|---|
| one row's own number (balance, stock) | one conditional `UPDATE`, then count the rows |
| a row must not change between read and write | a version column; no row changed → 409 or 412 |
| a rule over rows you only read (quota, no overlap) | a constraint if one fits; else lock the parent row, or `SERIALIZABLE` with retry |
| a short, hot section where retries pile up | `SELECT … FOR UPDATE` with a lock timeout |
| a report from one moment | read-only `REPEATABLE READ`, kept short |

Raising the isolation level where one conditional `UPDATE` would do turns a tiny lock into aborted transactions.

## Detectors

1 an outside call or publish before the commit · 2 each repository opens its own transaction · 3 read, change in memory, save, with no guard · 4 hand-written `BEGIN` whose error path skips `ROLLBACK` · 5 held over a slow read or a loop of calls. Proof: database `transaction-scan`.
