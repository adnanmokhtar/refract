# Precedents: Performance (measurement, plans, N+1, request path, memory, caching, scale, browser)

The verifier opens this for a cost candidate and every "this is slow" claim ([`refute-before-report.md`](../refute-before-report.md) § 4).
Correctness of data is in [`data.md`](data.md). A match makes the candidate **Hardening**; the **Flips** evidence makes it a candidate
again. Numbers are stable. Read versions from the lockfile.

## Measurement

1. **A claim with no measurement or scaling run is Unconfirmed,** with the probe from [`proof-oracles.md`](../proof-oracles.md).
2. **A proven defect with no p95 is still a finding,** ranked by a written `ESTIMATED` model (N × latency × rate).
3. **A delta inside the noise band is NO-CHANGE;** the band is three or more runs of the unchanged code.
4. **A plan from a dev database proves nothing.** Use production-shaped data with `ANALYZE`, or `auto_explain`. `enable_seqscan = off` shows only that an index can be used.
5. **Read `stats_reset` first;** counters after a reset or restart mean nothing.
6. **A micro-benchmark win is not a request win** until the function's share is known.

## Plans and indexes

7. **A Seq Scan** is right on a small table or a broad predicate. Flips: large in production, selective, on a hot path.
8. **A missing FK index** is not always a finding. Flips: the parent is deleted or its key updated, or the column is joined or filtered.
9. **Who creates the FK index:** InnoDB, Django, Rails `t.references`, EF Core do. On Postgres, TypeORM, Prisma, Sequelize, Drizzle, Laravel `constrained()`, JPA, GORM and MikroORM do not. Read the migration.
10. **`idx_scan = 0` is not "drop it":** not for a constraint, under 30 days of counters, or with a replica unread.
11. **Leading column:** Postgres 18 can skip-scan a prefix with few values; MySQL only in narrow cases. Prove by `EXPLAIN`.
12. **An advisor's index is a candidate;** weigh its write cost.
13. **Indexable after all:** `LIKE 'x%'` with `text_pattern_ops`, `lower(email)` with its expression index, a partial index the query repeats.
14. **UUIDv4 keys are a trade-off.** UUIDv7 leaks creation time.

## N+1 and query shape

15. **SQLite in process, or N fixed small by the domain, is not N+1.** 16. **Prisma batches `findUnique` in one tick,** not `findMany` or a sequential loop.
17. **DataLoader, chunked `IN`, identity-map hits are not N+1.** 18. **Nor is a relation loaded upstream:** read the query that built the list.
19. **A per-request query cache hit is no round trip.**
20. **Unbounded is about growth:** a lookup table read whole is fine. 21. **Counting rows you use anyway is fine.** 22. **Streaming a large export is the remedy.**

## Request path

23. **Sync APIs at boot, in a CLI or a build are fine.** 24. **Dependent awaits are not sequential waste.** 25. **Fan-out over a constant list is bounded.**
26. **CPU work needs its input size.** 27. **Thread-per-request servers have no event loop to stall;** the finding there is capacity.
28. **Python caches `re` patterns.** 29. **A thin client over a shared agent is cheap.** Flips: a new agent, pool or connection per call.

## Memory

30. **A map keyed by a fixed set is a cache.** Flips: the key comes from requests or users. 31. **One snapshot is no leak:** show growth over three batches after a forced GC.
32. **An LRU with `max` is bounded.** 33. **A request-scoped unit of work is bounded.** Flips: one is carried across a worker loop.

## Caching

34. **Immutable or versioned keys need no TTL.** 35. **No tenant in the key is fine for global data.** Flips: any field depends on tenant, user, locale or permission (to security).
36. **"A cache in front" clears nothing** until its key, hit ratio and miss path are known.

## Capacity

37. **A bigger pool is not a fix;** the finding is pools × instances over the server's budget. 38. **An unbounded public list is a finding here.**
39. **Admin paths are not exempt:** few calls, largest N. 40. **A load test counts only at stated parity.**

## When a measured delta is not real

41. Three runs a side can never be significant; take ten. 42. Re-running until p < 0.05. 43. Significant but under the practical floor. 44. All A then all B, not interleaved.
45. Cold against warm. 46. Shared CI runners: gate on counts. 47. "1000 times faster": dead code. 48. A closed-model load test hides the tail.
49. Averaged p99. 50. Faster because it failed. 51. Debug builds, emulators, one Lighthouse run. 52. One side paid for a GC.

## Cleared by version

53. `synchronized` under virtual threads: JDK 24. 54. `time.After` in a loop: Go 1.23. 55. No `automaxprocs`: Go 1.25. 56. `__del__` cycles: Python 3.4.
57. `try` in a loop: Python 3.11. 58. GIL contention: free-threaded builds only. 59. Missing `useMemo`: React Compiler on. 60. Unstable Compose lambda: Kotlin 2.0.20.
61. `inlineRequires`: React Native's default. 62. Flutter `const`, shader jank: Impeller. 63. R8 full mode: AGP 8. 64. Barrel imports on Next's `optimizePackageImports` list.
65. `trackBy`, OnPush: Angular 21, 22. 66. `n/no-sync` at module top level. 67. As § 16, Prisma 2 to 7.
68. A lazy-loading guard proves no N+1 on Laravel with automatic eager loading: count queries. 69. Sibling `populate` explosion: MikroORM 7 is safe, 6 is not.

**An upgrade brought these:** 70. Prisma 7's `pg` adapter waits forever for a connection. 71. Node's 5 s `keepAliveTimeout` behind a balancer is still a finding through 26.

## Scale, overload, queues

72. **A client factory or an outer deadline sets the timeout.** Defaults: httpx 5 s, .NET 100 s; `fetch`, axios and `requests` none. Flips: per phase while the body drips, or shorter than callee × attempts.
73. **One replica by design is latent.** Flips: an autoscaler, PM2 cluster, several workers.
74. **Signed stateless sessions scale.** Flips: a secret made at boot; session, CSRF, OAuth `state` or PKCE in memory.
75. **A shared store is the control.** Flips: the library's in-memory default, or a lock on a side effect with no fencing.
76. **One scheduler, a CronJob or a database lock runs a tick once.** Flips: a lease with no fencing, no `concurrencyPolicy: Forbid`.
77. **A migration at boot is clear only when the runner locks and waits.** A one-off Job or release phase is clear; ORM auto-sync never is. Flips: a transaction-mode pooler, or a migration longer than the wait. Rows by version: `broker-semantics.md` MG1 to MG14.

| Runner | Replicas booting together |
|---|---|
| MikroORM, TypeORM, Sequelize, Drizzle, Django, Alembic, Doctrine, goose without its locker | **no lock**, all run it |
| Laravel `--isolated` | skips and exits 0, even on a stale lock |
| Rails | the others crash |
| Prisma Migrate | wait 10 s, then fail |
| Flyway, Liquibase, Knex, golang-migrate, EF Core 9 (not its SQL scripts) | **wait** (a killed Liquibase leaves its lock) |

78. **A Socket.IO adapter, object storage, an outbox** reach every replica. Lost telemetry is accepted.
79. **Overload controls may live at the edge.** Not in the repo: Unconfirmed. No load shedding alone is Hardening.
80. **Readiness may follow a per-pod dependency.** Liveness on a shared one never clears.
81. **Serial queues and low concurrency may be chosen.** Flips: the arithmetic shows a growing backlog, or a side effect with no dedupe. 82. **Herding needs one shared minute or TTL.**

## Browser

83. **`loading="lazy"` below the fold is right;** on the LCP element it is the finding. 84. **A lazy route chunk is not initial load.** 85. **High TBT with good field INP is no defect.**
86. **`async`, `defer`, `module` do not block render.** 87. **A text LCP needs no preload.** 88. **Duplicates only in server bundles are free.** 89. **plugin-legacy chunks are skipped by modern browsers.** 90. **Dev-server numbers mean nothing.**

## Two that are findings

91. **Keep-alive is ordered hop by hop:** the upstream idle timeout is shorter than the next hop's keep-alive, or a request meets a closed connection (502). An unset hop has its default (Caddy 2 m, ingress-nginx upstream 60 s, Node 5 s).
92. **A fleet lock guards only what runs after it.** Effects before the first lock call run on every replica. Clear when the effect is the replica's own.
