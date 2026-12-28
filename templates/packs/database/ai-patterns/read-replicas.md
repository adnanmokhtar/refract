---
name: read-replicas
description: "Which reads may go to a replica and which must stay on the primary, three ways to read your own write, routing by lag, and what a failover loses."
kind: ai-pattern
pack: database
---

# Pattern: Read Replicas

> **Rule:** a replica shows the recent past. A read goes there only if that is acceptable. A read after one's own write, or one that decides something, goes to the primary or waits for a known position.

## Sort the reads

- **Primary:** login and permission checks; a balance, stock or limit before a write; "does this already exist?"; anything the same person just wrote. A revoked permission that still works is a hole.
- **Replica:** dashboards, reports, search, feeds, exports.
- A read sent to the primary on purpose after a write is right: leave it.

## Reading one's own write

1. **Pin:** after a write, that session reads from the primary for longer than the p99 lag. Enough for most.
2. **Position:** keep the write's position (Postgres LSN, MySQL GTID) and read a replica only once it has passed it.
3. **Always primary** for a few entities.

A proxy that splits by statement type does not solve this: a `SELECT` right after an `UPDATE` still goes to the replica.

## Lag

Route and alert by the p99, not the average, and take a slow replica out of rotation by itself. It grows with write bursts, long transactions and schema changes. Postgres `pg_last_xact_replay_timestamp()` also climbs when nothing is written: compare positions with `pg_wal_lsn_diff`. MySQL `Seconds_Behind_Source` is coarse; Aurora `AuroraReplicaLag`.

## Failover

Written down and practised. An asynchronous replica **loses the last writes** when promoted. Synchronous replication removes that loss, slows every write, and a stalled replica can then stop them.

Check: `connection-config-scan` §8. Each target has its own connection limit.
