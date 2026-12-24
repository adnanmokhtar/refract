---
name: connection-pooling
description: "Pattern: Connection Pooling — every app talks to the DB through a bounded pool sized to the server's real connection ceiling, in the right pooler mode, never a raw connection per request."
kind: ai-pattern
pack: database
---

# Pattern: Connection Pooling

> **Rule:** each process has one bounded pool, and all pools together stay under the server's limit. Not one connection per request, not a guessed size.

A one-connection script or a file database needs none of this.

## The arithmetic

`pool max × processes × replicas + other clients ≤ max_connections − reserved`

- Read each term: `SHOW max_connections`, `superuser_reserved_connections`, `max_wal_senders`; MySQL `max_connections`. Count workers, jobs, migrations, dashboards, people, and the extra copies during a rolling deploy.
- 20 copies with 30 each is 600; Postgres allows 100 by default.
- **Per process:** start near `cores × 2` of the database, shared out; 5 to 20 is usual. More makes it slower. Measure where throughput stops rising.
- Over the limit: a server-side pooler or smaller pools, not a higher `max_connections`.

## Every setting, on purpose

```ts
new Pool({
  max: 10,                                     // from the arithmetic above
  connectionTimeoutMillis: 3_000,              // wait for a free connection, then fail
  idleTimeoutMillis: 30_000,
  maxLifetimeSeconds: 1_800,                   // below any proxy or server cut-off
  statement_timeout: 15_000,
  lock_timeout: 3_000,
  idle_in_transaction_session_timeout: 10_000, // one does not cover another
});
```

Setting them on the role or the pooler is as good, and covers every client. Check each client separately: the worker's is often the one forgotten.

## Pooler modes

- **Session:** everything works, little is saved.
- **Transaction:** many clients on few connections. Breaks what lives across transactions: named prepared statements (PgBouncer 1.21+ can track them), `SET` (use `SET LOCAL`), `LISTEN`, session advisory locks, temporary tables. The sign: "prepared statement does not exist", now and then.
- **Statement:** no transactions at all. Rare.

**Serverless:** a burst of 500 calls is 500 connections. A proxy in front (PgBouncer, RDS Proxy, a data API), pool of 1 per instance, client made outside the handler.

## Reading the symptom

| Seen | Usually | Then |
|---|---|---|
| "too many clients" | the total is over the limit | pooler, smaller pools |
| Waiting for a connection | held too long; seldom too few | find what holds it: a slow query, a network call in a transaction, a missing release |
| Busy CPU, few queries | pool too large | make it smaller |
| "closed unexpectedly" after a failover | connections live too long | lifetime, a light check |
| Count grows and never falls | not released on an error path | release in `finally` |

By layer: Hikari `maximumPoolSize`, `maxLifetime`, `connectionTimeout` · SQLAlchemy `pool_size` + `max_overflow`, `pool_recycle`, `pool_timeout` · Prisma `connection_limit`, `pgbouncer=true` · Django `CONN_MAX_AGE`, one per thread · Go `SetMaxOpenConns`, unlimited by default.

Detector: `connection-config-scan`; a call held inside a transaction is `transaction-scan` §1.
