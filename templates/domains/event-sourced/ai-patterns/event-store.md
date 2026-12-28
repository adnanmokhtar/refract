---
name: event-store
description: "Pattern: event sourcing with a safe append, readable old events, and views that can be rebuilt"
kind: ai-pattern
---

# Pattern: event sourcing

Only where history itself is the product; otherwise a table with an audit log costs far less, since every shape you write is kept for ever.

The log: `event_id` unique, tenant, stream, `stream_version`, type, `shape` (the event's shape, not the stream's version), data, meta (actor, correlation, cause), `occurred_at`, and **unique (tenant_id, stream, stream_version)**: two writers, one wins. Plus the two columns readers order by:

```sql
position bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
tx       xid8 NOT NULL DEFAULT pg_current_xact_id(),
-- a view reads, under its own locked position row:
SELECT * FROM events
 WHERE (tx, position) > ($1::xid8, $2) AND tx < pg_snapshot_xmin(pg_current_snapshot())
 ORDER BY tx, position LIMIT 500;        -- index (tx, position); a slow writer is waited for, not passed over
```

Make the append the first write of its transaction: `tx` is given at the first write.

- **Write**: read the stream, upcast, decide, append with `expected: version`. A unique violation means load again, decide again.
- **View**: upsert by key with the event's time; rows and position in one transaction; one runner.
- **Things that act** (mail, payment) keep their own record of what they did, and a rebuild never runs them.
- **Names** say what happened, with meaning: `OrderCancelled` with its reason, not `OrderUpdated`. The event holds what a reader will need (the price then); a later look-up gives today's answer.
- **New shape or new type.** Same meaning, new fields: raise `shape`. New meaning: a new type.
- **A ready store** (KurrentDB, Marten, Axon) gives order, subscriptions and version checks, but several clients check no version unless you pass one. Kafka alone has no check per stream.
- **Snapshots** only after loading is measured too slow, with a shape number, all deletable. The stream's version comes from the last event, never from counting what you loaded.
- **After a save** the view is a moment behind: return what the command decided, or wait for the position.
- **Other services** get a separate, small message with its own contract, not your inner events. Two streams change through a process with a way back (`ai/patterns/saga.md`).
- **Rebuild** in a second table, catch up, compare, switch names in one transaction (`/replay-projection`).

Design and review: `@event-sourcing-architect`.
