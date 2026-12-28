---
name: connection-pooling
description: "How to size, limit and place a connection pool: the arithmetic across copies, every timeout set on purpose, what a transaction pooler breaks, and what each symptom means."
kind: ai-pattern
pack: database
---

# Pattern: Connection Pooling

> **Rule:** each process has one bounded pool, and all pools together stay under the server's limit. Not one connection per request, not a guessed size.

## The arithmetic

`pool max × processes × replicas + other clients ≤ max_connections − reserved`

- Other clients: workers, jobs, migrations, dashboards, people, and the **extra copies during a rolling deploy**. Postgres allows 100 by default and keeps some for superusers and WAL senders.
- Total for the database: start near `cores × 2`, shared out. A bigger pool is usually slower: measure where throughput stops rising.
- Over the limit: a server-side pooler or smaller pools, not a higher `max_connections`.
- Serverless: each instance is its own pool. A proxy in front, a pool of 1, the client made outside the handler.

## Every setting, on purpose

Each client sets a maximum, a wait for a free connection, an idle time, a lifetime below any proxy's cut-off, and three limits that do not cover for each other: statement, lock, idle in transaction. On the role or the pooler is as good, and covers every client. The worker's client is the one usually forgotten. Defaults by driver: the sheets of the `n-plus-one-scan` skill.

## Pooler modes

Transaction mode breaks what outlives a transaction: named prepared statements (PgBouncer 1.21+ can track them), `SET` (use `SET LOCAL`), `LISTEN`, session advisory locks, temporary tables. The sign is "prepared statement does not exist", now and then.

## Reading the symptom

| Seen | Usually | Then |
|---|---|---|
| Waiting for a connection | held too long; seldom too few | find what holds it: a slow query, a network call in a transaction, a missing release |
| Busy CPU, few queries | pool too large | make it smaller |
| "closed unexpectedly" after a failover | connections live too long | a lifetime, a light check |
| Count grows and never falls | not released on an error path | release in `finally` |

Check: `connection-config-scan`.
