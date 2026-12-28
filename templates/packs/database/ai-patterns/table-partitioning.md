---
name: table-partitioning
description: "When splitting one table into partitions pays, the unique-key limit that decides whether it can be done, what it costs to run, and the measurements that would justify sharding."
kind: ai-pattern
pack: database
---

# Pattern: Partitioning + the sharding threshold

> **Rule:** partition for a named gain (a plan that reads less, or old data dropped at once), never "for scale". Shard last, with measurements, because the shard key cannot be changed later.

## Can you partition at all?

**Every unique key, the primary key included, must contain the partition column**, on Postgres and MySQL. A table keyed by `id` cannot be split by `created_at` until its key is `(id, created_at)`: that changes every foreign key and relation to it, and `id` alone is no longer guaranteed unique. Price it as a schema migration. MySQL also allows no foreign keys to or from a partitioned table.

## What it buys

1. **Reading less**, only when the query filters on the partition column. Every other query reads all partitions and pays more to plan.
2. **Dropping old data at once.** Postgres `DROP` or plain `DETACH` still takes an exclusive lock on the parent for a moment: `DETACH … CONCURRENTLY` (14+), or a lock timeout.

By range of time gives both. By hash gives neither: only for measured write contention.

## What it costs

- Partitions must exist before the data comes. Automate it (`pg_partman`, the event scheduler) and alert ahead: "no partition from midnight on the 1st" is the usual incident.
- Each index exists once per partition, and a query that cannot prune locks them all: many partitions times many indexes ends in lock-manager waits.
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

Not for size, not for CPU. Before naming a key, bring the measurement, the top queries with the one shard each lands on, and the plan to split again. If no key keeps most queries on one shard, sharding makes it slower. Not your own routing: a distributed engine or a routing layer, by ADR.
