---
name: event-sourcing
description: "Pattern: event sourcing with a safe append, readable old events, and views that can be rebuilt"
kind: ai-pattern
---

# Pattern: event sourcing

**Use it** when the law or the product asks for the full history, when "what was it on Tuesday" is a daily question, or when several views come from the same writes. **Not** for plain records, or because it sounds modern: every shape you write is kept for ever.

Command → stream loaded from its events → new events → log → views.

```sql
CREATE TABLE events (
  position       bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  tx             xid8 NOT NULL DEFAULT pg_current_xact_id(),       -- lets readers wait for slow writers
  event_id       uuid NOT NULL UNIQUE,
  tenant_id      uuid NOT NULL,
  stream         text NOT NULL,                                    -- 'order-<id>'
  stream_version int  NOT NULL,
  type           text NOT NULL,
  shape          int  NOT NULL,                                    -- the event's shape, not the stream's version
  data           jsonb NOT NULL,
  meta           jsonb NOT NULL,                                   -- actor, correlation, cause
  occurred_at    timestamptz NOT NULL,
  UNIQUE (tenant_id, stream, stream_version)                       -- two writers, one wins
);
CREATE INDEX ON events (tx, position);                             -- the order views read in
GRANT INSERT, SELECT ON events TO app;                             -- app is not the owner
```

```ts
// Decide, then append. A unique violation means someone was faster: load again, decide again.
const { events, version } = await store.read(tenantId, `order-${id}`);
const order = Order.from(events.map(upcast));                      // apply() only sets fields
await store.append(tenantId, `order-${id}`, order.cancel(reason), { expected: version });

// View: rows and position move together. One runner per view.
await db.transaction(async (tx) => {
  const from = await positions.lock(tx, "order_summary");          // SELECT ... FOR UPDATE; { tx, position }
  const batch = await tx.query(
    `SELECT * FROM events
      WHERE (tx, position) > ($1::xid8, $2) AND tx < pg_snapshot_xmin(pg_current_snapshot())
      ORDER BY tx, position LIMIT 500`, [from.tx, from.position]);
  for (const e of batch) await orderSummary.on(tx, upcast(e));     // update-or-insert by key, e.occurred_at
  if (batch.length) await positions.set(tx, "order_summary", batch[batch.length - 1]);
});

// Old shape in, new shape out. Pure, and tested on events copied from production with personal data masked.
const upcast = (e: Stored) =>
  e.type === "OrderPlaced" && e.shape === 1 ? { ...e, shape: 2, data: { ...e.data, currency: "EGP" } } : e;
```

Make the append the first write of its transaction: the number that orders readers is given at the first write.

## The choices

- **A ready store** (KurrentDB, Marten, Axon) gives order, subscriptions and version checks. Several clients check no version unless you pass one. Kafka alone has no check per stream.
- **New shape or new type.** Same meaning, new fields: raise `shape`. New meaning: a new type.
- **Snapshots** only after loading is measured too slow. Load the snapshot, then the events after its version. The stream's version comes from the last event, never from counting what you loaded.
- **After a save** the view is a moment behind. Return what the command decided, or wait for the position.
- **Other services** get a separate, small message with its own contract, not your inner events.

## Rebuild with readers on

Build a second table from zero, let it catch up, compare, then switch names in one transaction and keep the old one. Emptying the live table shows users an empty screen until it ends.

## What goes wrong

| Seen | What it does |
|---|---|
| `WHERE position > last` on a serial | an event that committed late is never read |
| a view asks the carrier's service for a name | each rebuild gives another answer |
| a field renamed in the class only | every old event reads as empty |
| `default: log.warn(...)`, position moves on | the new event type is missing from the view |
| mail sent from a view | a rebuild mails every customer again |

Design and review: `@event-sourcing-architect`. Rule: `.claude/rules/event-sourcing-discipline.md`.
