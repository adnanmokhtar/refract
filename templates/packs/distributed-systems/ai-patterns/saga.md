---
name: saga
description: "A change over several services that ends done or undone: undos registered before each call, saved progress, half-done data others can see, one coordinator or events."
kind: ai-pattern
pack: distributed-systems
---

# Pattern: Saga

> **Hard rule:** a change over several services is a row of local transactions, each with an undo that is safe twice, with progress saved after every step. 2PC, "retry it all", or a step with neither an undo nor a note that it has none is not allowed.

**Use it** when two or more services must all finish or all be undone. **Not** in one database (a transaction), nor when nothing has to be undone (an outbox and a consumer that is safe twice).

**One coordinator** (orchestration) for three steps or more: you can see where it is. **Services reacting to events** (choreography) for two or three.

## Shape

```ts
async function placeOrder(order) {
  const undo = [];
  try {
    undo.push(() => stock.release(order.id));            // before the call: a timeout may have reserved
    await stock.reserve(order.id, order.lines);
    undo.push(() => payments.refund(order.id));          // does nothing if there was no charge
    await payments.charge(order.id, order.total);        // key from order.id
    await shipping.book(order.id);                       // the last step that can fail
  } catch (err) {
    const failed = [];
    for (const step of undo.reverse()) await step().catch((e) => failed.push(e));
    if (failed.length) await alertStuck(order.id, failed);
    throw err;                                           // undone is still failed
  }
  await mail.confirm(order.id).catch(log.warn);          // cannot be undone, so it is last
}
```

As written it forgets everything if the process dies. Run it on a durable engine, or save `{ saga_id, step, status }` with each step and go on from there.

- **Each step and each undo** has its own reserve on `(saga_id, step)`, and a timeout.
- **An undo that keeps failing** is retried with growing waits, then goes to a person, by a written page: `/add-saga` writes `ai/runbooks/saga-recovery.md`.
- Not inside a request: start it, answer "accepted".

## Others see the middle

Steps commit one by one, so others can read or change half-done data. Choose for each entity:

- **A pending mark** on the row; others wait, skip or refuse. The usual choice.
- **Add and subtract** instead of setting, so order does not matter.
- **Read again before writing,** with a version, and stop if it changed.
- **Order the steps** so that the risky one is late.
- **By value:** stricter for large amounts.

Build: `/add-saga`. Checks: `workflow-scan` § 4 to § 6 (`V322`). Engine design: `@workflow-orchestrator`.
