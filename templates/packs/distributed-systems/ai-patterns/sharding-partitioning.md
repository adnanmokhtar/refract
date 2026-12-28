---
name: sharding-partitioning
description: "Splitting data over machines: when the numbers justify it, how to choose the key, slots instead of modulo, hot keys, and moving a slot while live."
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

Hash the key into a **fixed** number of slots, far more than machines (4096), and keep a small table from slot to machine. Adding a machine moves some slots and changes the map; `hash % machines` moves nearly every row each time. Consistent hashing with many points per machine does the same. Ranges are good for scans and bad for keys that grow.

- **One hot key:** split it (`key#0` to `key#7`, joined on read), cache it, or give that tenant its own machine.
- **Moving a slot while live:** write both, copy, compare, switch, remove. Leave room so that it is rare.
- **Queues and streams follow the same rules:** the key gives the order, the largest key gives the lag, and more partitions later change which one a key goes to.

The sums: `@capacity-planner`.
