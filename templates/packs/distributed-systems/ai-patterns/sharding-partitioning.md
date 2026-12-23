---
name: sharding-partitioning
description: 'Pattern: Sharding & Partitioning (partition keys, consistent hashing, hot partitions)'
kind: ai-pattern
pack: distributed-systems
---

# Pattern: Sharding & Partitioning

> **Hard rule:** split data over machines only when the numbers show one cannot take the **writes** or hold the data, after a bigger machine and read replicas. The key has many values, no value much larger than the rest, and is what most queries filter by; and there is a plan for adding a shard.

**Not** for a small table "to be safe", nor when most work joins or changes several entities at once: those then cross machines for ever.

## The key decides everything

| It must be | Otherwise |
|---|---|
| Many values | `status`, `country`: a few huge shards |
| Even | one tenant with most of the traffic sits on one shard |
| In the query | every read asks every shard |
| Not only growing | a time or a sequence sends every new write to the last shard |

Things changed together get the **same key**. Where spread and queries disagree, follow the most common query and keep a second index for the rest.

## Shape

```ts
const SLOTS = 4096;                                          // fixed for ever; far more than machines
const slotOf = (tenantId) => murmur3(tenantId) % SLOTS;
const shardOf = (tenantId) => slotMap[slotOf(tenantId)];     // a small table: slot → machine
```

Adding a machine moves some slots and changes the map. `hash % machines` moves nearly every row each time. Consistent hashing with many points per machine does the same as slots. Ranges are good for scans and bad for keys that grow.

- **One hot key:** split it (`key#0` to `key#7`, joined on read), cache it, or give that tenant its own machine.
- **Moving a slot while live:** write both, copy, compare, switch, remove. Leave room so that it is rare.
- **Queues and streams follow the same rules:** the key gives the order, the largest key gives the lag, and more partitions later change which one a key goes to.

## Wrong

A split with no measured limit. A key that is `created_at` or a status. Transactions over shards on a busy path. `% N` with N expected to change.

The sums: `@capacity-planner`.
