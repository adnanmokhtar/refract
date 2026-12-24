---
name: sharding-partitioning
description: "Pattern: Partitioning (and the sharding threshold) — when splitting one table into partitions pays, the unique-key constraint that decides whether you can, and the measured signal that would ever justify sharding."
kind: ai-pattern
pack: database
---

# Pattern: Partitioning + the sharding threshold

> **Rule:** partition for a named gain (a plan that reads less, or old data dropped at once), never "for scale". Shard last, with measurements, because the shard key cannot be changed later.

**Partitioning** splits a table inside one database; queries stay the same. **Sharding** splits data over several databases; the application chooses, and queries across them end.

## Can you partition at all?

**Every unique key, the primary key included, must contain the partition column.** Postgres and MySQL both. So a table keyed by `id` cannot be split by `created_at` until its key is `(id, created_at)`. That changes every foreign key and relation to it, and `id` alone is no longer guaranteed unique. If other tables point at it, this is a schema migration: price it as one. (MySQL also allows no foreign keys to or from a partitioned table.)

```sql
CREATE TABLE events (
  id uuid NOT NULL, created_at timestamptz NOT NULL, payload jsonb,
  PRIMARY KEY (id, created_at)
) PARTITION BY RANGE (created_at);
CREATE TABLE events_2026_01 PARTITION OF events
  FOR VALUES FROM ('2026-01-01') TO ('2026-02-01');
```

## What it buys

1. **Reading less**, only when the query filters on the partition column. Others read every partition and pay more to plan. Look for it in the plan.
2. **Dropping old data at once:** no scan, no locks, nothing to clean up. Right for events, logs, sessions (`data-retention-pii.md`).

By range of time gives both. By list, for a few fixed values. By hash gives neither: only for measured write contention.

## What it costs

- Partitions must exist before the data comes. Automate it (`pg_partman`, the event scheduler) and alert ahead: "no partition from midnight on the 1st" is the usual incident.
- Each index exists once per partition. Too many partitions slow planning.
- An existing large table must be copied or attached step by step.

## Is it sharding you need?

| Measured, after tuning | Move |
|---|---|
| Reads fill the primary | fix queries, cache, replicas |
| One query dominates | `indexing-strategy.md` |
| Old rows never read | expire, partition, archive |
| Hot data outgrows memory | more memory, or partition |
| **Writes fill the largest machine** | shard |
| Data must stay in a country | shard by region |

Not for size, not for CPU. Before naming a key, bring the measurement, the top queries with the one shard each lands on, and the plan to split again. Tenant or account id usually works; time and counters send every write to one shard. If no key keeps most queries on one shard, sharding makes it slower.

Do not write your own routing: a distributed engine or a routing layer, by ADR. No transactions across shards, no per-shard counters as ids.
