---
name: read-replicas
description: "Pattern: Read Replicas — read traffic routed to replicas MUST tolerate replication lag; read-your-writes-sensitive reads go to the primary or use a consistency token."
kind: ai-pattern
pack: database
---

# Pattern: Read Replicas

> **Rule:** a replica shows the recent past. A read goes there only if that is acceptable. A read after one's own write, or one that decides something, goes to the primary or waits for a known position.

Replicas help reads, never writes (`sharding-partitioning.md`). Consistency theory: the distributed-systems pack.

## Sort the reads

| Replica is fine | Primary |
|---|---|
| dashboards, reports, search, feeds, most lists | login and permission checks |
| exports | balance, stock or limit before a write |
| "recently viewed" | "does this already exist?" |
| | anything the same person just wrote |

A stale chart is a shrug. A revoked permission that still works is a hole. **A read sent to the primary on purpose after a write is right: leave it.**

## Reading one's own write

1. **Pin:** after a write, that session reads from the primary for longer than the p99 lag. Enough for most.
2. **Position:** keep the write's position (Postgres LSN, MySQL GTID) and read a replica only once it has passed it.
3. **Always primary** for a few entities.

```ts
async function readerFor(session) {
  const recent = Date.now() - (session.lastWriteAt ?? 0) < PIN_MS; // PIN_MS > p99 lag
  return recent || (await replicaLagMs()) > MAX_LAG_MS ? primary : replica;
}
```

A proxy that splits by statement type does not solve this: a `SELECT` right after an `UPDATE` still goes to the replica.

## Lag

Grows with write bursts, long transactions, schema changes and vacuum. Route by the p99, not the average. Postgres `pg_last_xact_replay_timestamp()`, `pg_wal_lsn_diff`; MySQL `Seconds_Behind_Source` (coarse), GTID; Aurora `AuroraReplicaLag`. Alert on it, and take a slow replica out of rotation by itself.

## Failover

Written down and practised: who promotes, how long, and that an asynchronous replica **loses the last writes** when promoted. Synchronous replication removes that loss and slows every write; a stalled replica can then stop them.

Each target has its own connection limit (`connection-pooling.md`).

By layer: Rails `connected_to(role: :reading)` · Django `db_for_read` · TypeORM `replication` · Prisma read-replica extension, `$primary()` · Aurora reader endpoint.

Detector: `connection-config-scan` §8. Unused replicas and reports on the primary are capacity questions.
