---
name: event-sourcing
description: "Pattern: Event Sourcing"
kind: ai-pattern
pack: distributed-systems
---

# Pattern: Event Sourcing

> **Hard rule:** the log of events is the truth, and it only grows. State comes from replaying it. A stored event is never edited or deleted; a mistake is corrected by another event.

**Use it** when the law asks for the full history, when "what was it on Tuesday" is a real question, or when many views come from the same writes. **Not** for plain records: a table and an `audit_events` table do that.

## Shape

Command → aggregate, loaded from its events → new events → store → projections.

```ts
async function shipOrder(id, cmd) {
  const { events, version } = await store.read(`order-${id}`);
  const order = Order.from(events);            // apply(): only sets state, no clock, no calls
  const next = order.ship(cmd);                // checks the rules, returns [OrderShipped]
  await store.append(`order-${id}`, next, { expectedVersion: version });   // else reload and decide again
}
```

- **Event:** past tense, small, everything replay needs; type, version, aggregate id and version, time, actor, correlation, cause, tenant, its own id.
- **Table of your own:** append only, `UNIQUE (aggregate_id, version)`, and an order for readers that does not skip rows committed late.
- **Expected version** on every append that follows a decision. Several clients check nothing by default.
- **Projections** save their position with their rows, and can be rebuilt from zero; a test does it.
- **Snapshots** only when loading is measured too slow. They have a version and can all be deleted.
- **New shape:** an upcaster on read, or a new version of the type.
- **Erasing a person:** encrypt their fields with a key you can destroy. Decide it before the first event.

## Wrong

Editing an event. `OrderChanged`. An `apply` that sends a mail or reads the time: it happens again on replay. Asking the log questions in a request instead of a view. Sending events to other services with no contract.

Checks: `event-contract-scan` § 6 to § 9. Design and review: `@event-sourcing-architect`. Drift: `reconciliation.md`.
