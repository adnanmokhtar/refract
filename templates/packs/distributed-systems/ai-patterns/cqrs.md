---
name: cqrs
description: "Pattern: CQRS (Command Query Responsibility Segregation)"
kind: ai-pattern
pack: distributed-systems
---

# Pattern: CQRS (Command Query Responsibility Segregation)

> **Hard rule:** commands change the write model and return no view data; queries read views and change nothing. A view never writes back.

**Use it** when reads and writes have really different shapes: many joins, many views, far more reads. **Not** for plain create-read-update-delete, and not without somebody watching how far the views are behind.

## Shape

Command → write model (rules, one transaction) → event through the outbox → projection → view → query.

```ts
async function onOrderPaid(e) {                       // projection: safe twice, safe out of order
  await db.transaction(async (tx) => {
    if (!(await tx.inbox.insertIfNew('order_list', e.id))) return;     // position and rows together
    await tx.orderList.update({ id: e.orderId, version: { lt: e.version } },
                              { status: 'paid', version: e.version });
  });
}
```

- **Write side:** normal tables, rules enforced, strongly consistent.
- **Views:** flat, one per question, in whatever store answers it best. They set values; they do not add, unless the position is saved in the same transaction.
- **Late by nature.** Say how late, measure it, alert on it. A person who just saved reads the command's answer or the write model.
- **Rebuild:** build `v2` beside `v1` from the log, compare, switch. Without this a bug in a projection is permanent.
- A rule that must hold is checked on the write model, never on a view.

## Wrong

A query that writes. A projection that writes to the write model. Views updated inside the command's transaction: then a plain join would do. Splitting a form and its table.

Checks: `event-contract-scan` § 8 to § 10. Drift between a view and its source: `reconciliation.md`.
