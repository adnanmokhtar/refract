---
name: distributed-lock
description: 'Pattern: Distributed Lock (fencing tokens, leases, Redlock caveat)'
kind: ai-pattern
pack: distributed-systems
---

# Pattern: Distributed Lock

> **Hard rule:** a lock that protects **correctness** gives a number that only grows, and the protected write refuses an older one. A lock with no such fence only saves work. Expiry is longer than the work or renewed, and only the owner releases it.

**First ask whether you need one.** A unique constraint, `UPDATE … WHERE version = :v`, `INSERT … ON CONFLICT` or `FOR UPDATE` is simpler and right. A lock service is for work with no such place to stand: one leader, one migration, an outside resource.
**Say which kind it is:** for correctness, or only to avoid doing work twice. For the second, a simple lock is enough.

## Why a lock alone fails

A takes the lock and stalls. The lock expires, B takes it, A wakes and writes too. No lock service can see that. The write must.

## Shape

```ts
const lease = await locks.acquire('invoice-run', { ttlMs: 30_000 });   // SET key token NX PX, plus INCR for the fence
if (!lease) return;
try {
  for (const batch of batches) {
    if (!(await lease.renew())) return;                                // lost it: stop writing
    await db.query(
      `UPDATE runs SET cursor = $1, fence = $2 WHERE id = $3 AND fence <= $2`,   // an old holder changes 0 rows
      [batch.end, lease.fence, runId]);
  }
} finally { await lease.release(); }                                   // deletes only if the token is still ours
```

- Expiry is in the same command as the lock. Release compares the token in one script.
- **Postgres advisory locks:** the transaction kind (`pg_advisory_xact_lock`) through a pool; the session kind needs one connection kept, and breaks behind a transaction pooler.
- **Redlock** over several Redis nodes has no fence and trusts clocks: use it only to save work. For correctness use the database, or etcd and ZooKeeper with their revision as the fence.
- **No lock at all:** send everything about one thing to one consumer by its key.

## Wrong

A result not checked. A lock kept for less time than the longest run. A failed renewal ignored. A read, a decision and a write with nothing guarding them. Found by `coordination-scan`.
