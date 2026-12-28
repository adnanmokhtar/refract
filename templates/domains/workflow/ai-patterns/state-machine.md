---
name: state-machine
description: "Pattern: Workflow state machine (explicit transitions, guarded, idempotent, audited)"
kind: ai-pattern
---

# Pattern: Workflow state machine (explicit transitions, guarded, idempotent, audited)

When a record moves through named stages and wrong moves cost something. Processes of days across many services with their own timers: use an engine such as Temporal, and its rules.

## The table

One constant, state → event → `{ to, if, by, then }`: the condition, who may, and the outbox topics. End states are listed too, and may still answer an event:

```ts
awaiting_payment: { payment_received: { to: 'confirmed', if: amountMatches, by: 'system', then: ['order.confirmed'] },
                    expire: { to: 'cancelled', by: 'system', then: ['payment.void'] } },
cancelled:        { payment_received: { to: 'cancelled', by: 'system', then: ['refund.start'] } },  // paid too late
```

Events are named by what happened. A refund is its own record with its own states: `requested → sent → done | failed`; the order never says "refunded" before the money moved. Show the table to the product owner: gaps, such as a parcel that comes back, are easy to see. The screen offers the moves this person can make now from the same table. Data is fixed by an "admin correction" move with a reason, never a plain update.

## The only function that moves

In one transaction, in this order:

1. Lock the row, by the actor's tenant.
2. **History already has this event id: return the record as it is.** Before any other check.
3. Not in the table: refuse (409) with what is possible now. Then the person's right, then the condition, on the locked data.
4. Write status, `state_since`, the history row (from, to, event, who, why), and outbox rows with key `<event id>:<topic>`.

`history` is unique on `(order_id, event_id)`. The event id is the webhook's id, the request's idempotency key, or for a timer `expire:<state_since>`. A button without one: send the version the person saw, and answer "it has changed" when it differs.

Without a row lock: `UPDATE … WHERE id = ? AND version = ?`; zero rows means read again and decide again, not write anyway. One of the two is enough.

## Time limits

A job selects rows by status and `state_since`, in batches, and calls the same function with `expire`. It checks again, so a payment that arrived a second ago wins. `updated_at` is wrong here: any edit starts the clock again.

## Several services

Save the process as a row with its steps, `reserve stock → take payment → book carrier`, each `planned | done | undone | failed`, each with a key and an undo that can be repeated. A worker continues from the row, so a restart loses nothing; a list in memory with `try/catch` does. An undo that keeps failing ends in `needs_attention`, with an owner, never in "cancelled". Put the step that cannot be undone last.

## Changing the table

Add the state to readers first, then to the writer. For a removed state: stop entering it, move the rows with an event, then remove it. Keep a database check on the column's values.

Prove: a test over every (state, event) pair, allowed ones move and all others change nothing; the same event twice, also after the order has moved on; cancel and pay at the same moment, many times; a crash after commit still sends the message once; no `status =` outside this file.
