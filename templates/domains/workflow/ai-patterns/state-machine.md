---
name: state-machine
description: "Pattern: Workflow state machine (explicit transitions, guarded, idempotent, audited)"
kind: ai-pattern
---

# Pattern: Workflow state machine (explicit transitions, guarded, idempotent, audited)

**Use it** when a record moves through named stages and wrong moves cost something.

**Not** for one yes/no with no consequence, or for processes of days across many services with their own timers: use an engine.

## The table

```ts
type State = 'draft' | 'awaiting_payment' | 'confirmed' | 'shipped' | 'delivered' | 'cancelled';
type Event = 'submit' | 'payment_received' | 'ship' | 'deliver' | 'cancel' | 'expire';

const MOVES: Record<State, Partial<Record<Event, Move>>> = {
  draft:            { submit: { to: 'awaiting_payment', if: hasLines, by: 'owner' }, cancel: { to: 'cancelled', by: 'owner' } },
  awaiting_payment: { payment_received: { to: 'confirmed', if: amountMatches, by: 'system', then: ['order.confirmed'] },
                      cancel: { to: 'cancelled', by: 'owner', then: ['payment.void'] },
                      expire: { to: 'cancelled', by: 'system', then: ['payment.void'] } },
  confirmed:        { ship: { to: 'shipped', if: hasTracking, by: 'warehouse', then: ['order.shipped'] },
                      cancel: { to: 'cancelled', by: 'owner', then: ['refund.start'] } },
  shipped:          { deliver: { to: 'delivered', by: 'system' } },
  delivered:        {},                                                                        // end
  cancelled:        { payment_received: { to: 'cancelled', by: 'system', then: ['refund.start'] } },  // paid too late
};
```

A refund is its own record with its own states: `requested → sent → done | failed`. The order never says "refunded" before the money moved. Show the table to the product owner: gaps, such as a parcel that comes back, are easy to see.

## Example: the only function that moves

```ts
async function move(orderId: string, event: Event, by: Actor, opts: { eventId: string; reason?: string }) {
  return db.tx(async (tx) => {
    const order = await tx.orders.lock(orderId, by.tenantId);          // SELECT … FOR UPDATE
    if (!order) throw new NotFound();
    if (await tx.history.has(orderId, opts.eventId)) return order;     // repeat: before any other check

    const m = MOVES[order.status][event];
    if (!m) throw new NotAllowed(order.status, event);                 // 409, with what is possible now
    if (!can(by, m.by, order)) throw new Forbidden();
    const why = m.if?.(order);                                         // fresh, locked data
    if (why) throw new ConditionNotMet(why);

    await tx.orders.update(orderId, { status: m.to, stateSince: now(), version: order.version + 1 });
    await tx.history.insert({ orderId, eventId: opts.eventId, event, from: order.status, to: m.to, by: by.id, reason: opts.reason });
    for (const topic of m.then ?? []) await tx.outbox.add(topic, { orderId, key: `${opts.eventId}:${topic}` });
    return { ...order, status: m.to };
  });
}
```

`history` has a unique key on `(order_id, event_id)`. The event id is the webhook's id, the request's idempotency key, or for a timer `expire:<stateSince>`. A button without one: send the version the person saw, and answer "it has changed" when it differs.

Without a row lock: `UPDATE … WHERE id = ? AND version = ?`; zero rows means read again and decide again, not write anyway. One of the two is enough.

## Time limits

```sql
SELECT id, tenant_id, state_since FROM orders WHERE status = 'awaiting_payment' AND state_since < now() - interval '24 hours' LIMIT 500;
```

Then `move(id, 'expire', systemOf(tenant_id), …)` for each: `move` locks by the actor's tenant. The function checks again, so a payment that arrived a second ago wins. `updated_at` is wrong here: any edit starts the clock again.

## Several services

Save the process as a row with its steps: `reserve stock → take payment → book carrier`, each `planned | done | undone | failed`, each with a key and an undo that can be repeated. A worker continues from the row, so a restart loses nothing. A list in memory with `try/catch` does. An undo that keeps failing ends in `needs_attention`, with an owner. Put the step that cannot be undone last.

## Changing the table

Add the state to readers first, then to the writer. For a removed state: stop entering it, move the rows with an event, then remove it.

## Prove it

- A test over every (state, event) pair: allowed ones move, all others are refused and change nothing.
- The same event twice, also after the order has moved on: one move, no error.
- Cancel and pay at the same moment, many times: one wins, and the money is right.
- Crash after commit: the message still goes, once.
- Count `status =` outside this file: none.
