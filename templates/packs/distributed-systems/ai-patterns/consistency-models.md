---
name: consistency-models
description: 'Pattern: Consistency Models (CAP / PACELC / delivery semantics)'
kind: ai-pattern
pack: distributed-systems
---

# Pattern: Consistency Models

> **Hard rule:** every read that crosses a replica, a cache or a service says how old its answer may be, and which setting makes that true. "Strong" across services with no coordinator, "exactly-once delivery", and reading your own write from a lagging replica are not options.

**Use it** when choosing a store or a read path, and when someone says "I saved it and it is gone". **Not** inside one transaction on one database.

## Pick the weakest that still prevents a real mistake, per read

| Level | Promise | For |
|---|---|---|
| Linearizable | the latest committed write | locks, uniqueness, a balance that may not go below zero |
| Causal | never a reply before its post | comments, shared editing |
| Read your own writes | a person sees what they just saved | profile, settings, the page after a form |
| Eventual | the same in the end | counters, feeds, search |

- **During a network cut** a store refuses (consistent) or answers with old data (available). **The rest of the time** it trades speed for freshness. Most stores set this per query, so read the setting, not the product page.
- Common facts: a Postgres primary is current, its async replicas are behind; DynamoDB reads are eventual unless `ConsistentRead`; Cassandra needs `R + W > N`; Redis can lose an acknowledged write when it fails over.
- **Delivery:** at most once may lose, at least once may repeat. "Exactly once" is at least once plus an effect that is safe twice (`idempotency.md`).

## Shape

```ts
async function getProfile(userId, session) {
  const fresh = session.lastWriteAt > Date.now() - REPLICA_LAG_MAX_MS;   // this person just saved
  return (fresh ? primary : replica).profiles.findById(userId);
}
```

After a command, show what the command returned, or wait for the view to reach that version. Do not redirect to a list that is not updated yet.

## Wrong

A write, then a read from a replica, a cache or a projection as if it were current (`event-contract-scan` § 10). An eventual read that decides stock, money or access. A level claimed with no setting to point at. A delay nobody measures.

See also `distributed-lock.md`, `saga.md`, `cqrs.md`.
