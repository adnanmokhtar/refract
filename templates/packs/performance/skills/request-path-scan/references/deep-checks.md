# request-path-scan: deeper checks

Open one row, for a candidate the page did not settle.

| § | Also ask |
|---|---|
| 1 | Is the downstream rate limited, or does it need order? |
| 2 | Does the client cap itself (agent `connections`, a pool queue with a timeout)? With two requests at once, does the peak stay at the cap? |
| 4, 5 | What bounds the input: a validated size, a body limit? Is the cost fixed per call or growing? |
| 6 | Who sets the size: a remote server, the user, the table? Is the check before the bytes are held? The unbounded query itself is `query-shape-scan` §1. |
| 7 | A thin wrapper over a shared agent costs an object, not a socket: not a finding. |
| 12 | Does the caller's budget cover the sum of (timeout × attempts) plus waits? Is a caller's deadline passed on? |
| 13 | Order the whole chain, hop by hop: each hop's upstream idle time must be below the next hop's client keep-alive. Precedent 91 has the defaults (Caddy `keepalive` 2 min in front of ingress-nginx 75 s is the wrong way round). |
| 14 | One pool for every downstream lets one slow dependency starve the rest. Every tenant's job at :00 is load made in step: add jitter. |
| 15 | Is there a `startupProbe` for a slow boot? Is a shared readiness check a written decision? |
| 16 | Where do the CSRF token, OAuth `state` and PKCE verifier live? |
| 17 | Does a write on one replica clear the others? Does it hold permission data? Does "instance 0" mean one host or one process? |
| 18 | What does the limit protect? Login, code, coupon, money and stock limits are security class: still printed, `owner: security`. |
| 19 | Is the volume shared or per pod (`emptyDir`, `ReadWriteOnce`)? |
| 20 | Which process loads the scheduler? Does a CronJob set `concurrencyPolicy: Forbid`? Does the migration tool lock at this version? MikroORM, TypeORM, umzug, Drizzle, Django, Alembic and Doctrine do not; Prisma waits 10 s, then fails (precedent 77). |
| 21 | Does long-polling also need sticky sessions? |
| 22 | Is the loss acceptable (telemetry, cache warm-up)? Does an outbox already back it? |
| 23 | Concurrency × replicas × connections per job against the database pool. Is order per key needed? |
| 24 | A read then a write is not a reserve. SQS visibility should be at least 6 × the Lambda timeout. Does one bad message retry the whole batch? |

## Who owns a class when that pack is installed

| Class | Owner |
|---|---|
| Database calls per element; unbounded reads; pools and statement timeouts; calls inside a transaction | `n-plus-one-scan`, `query-shape-scan`, `connection-config-scan`, `transaction-scan` (database) |
| Size of a map, listeners, timers; cache keys, expiry, invalidation | `memory-growth-scan`, `caching-scan` (this pack) |
| Retries, breakers, redelivery, lock mechanics | `retry-deadline-scan`, `@resilience-reviewer`, `messaging-scan`, `coordination-scan` (distributed-systems) |
| Money, stock, quota and login limits held in one process; regex on input; GraphQL cost | `logic-race-scan`, `injection-scan`, `@api-security-reviewer` (security) |
| §11 | `complexity-scan` (algorithms) grades it; without that pack it is graded here |
| Migration at start | `deploy-safety-scan` §1 (devops) |

Not installed: grade it here and add `(owner pack not installed)`. Fixes for §1 and §2: `ai/patterns/parallel-io.md` § *Converting a loop* (backend), otherwise `/perf-fix`.
