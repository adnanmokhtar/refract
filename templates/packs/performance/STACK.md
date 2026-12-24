# Performance pack: stack assumptions

The pack needs, for the project's runtime: a CPU and heap profiler, a load-test tool, a query-plan tool, and, when there is a screen, a bundle analyzer and field vitals. A tool that is missing is named in the report, never guessed around. Commands per runtime: `skills/profile-endpoint/references/runtimes.md`.

## Inline examples in this pack

Examples lean on Node.js, Postgres and k6. Use the equivalent:

| Node + NestJS (illustrated) | Java + Spring | Python + FastAPI | Go (chi/gin) | .NET (ASP.NET Core) | Substitution source |
|---|---|---|---|---|---|
| `0x` / `node --cpu-prof` flamegraph | async-profiler / JFR | `py-spy record` | `pprof` HTTP endpoint | dotTrace / dotnet-trace | CPU / wall profiler |
| heap snapshots + `memlab analyze` | VisualVM / Eclipse MAT | `tracemalloc` / memory_profiler | `pprof -alloc_objects` | dotMemory | heap profiler |
| `Promise.all` / `pLimit` | `CompletableFuture.allOf` on a bounded executor | `asyncio.gather` / Semaphore | `errgroup.WithContext` | `Task.WhenAll` + `SemaphoreSlim` | bounded parallel I/O |
| TanStack Query / DataLoader (Node) | Reactor / RxJava + caches | aiocache / cachetools | singleflight | `IMemoryCache` / `IDistributedCache` | request-coalescing cache |
| `pg_stat_statements` | same (Postgres) / Performance Schema (MySQL) | same | same | same | DB query profiling |
| `EXPLAIN (ANALYZE, BUFFERS)` (Postgres) | same | same | same | same | query plan |
| k6 / Artillery script | same | same / Locust | same / vegeta | NBomber + same | load test |
| `size-limit` (frontend) | bundle analysis tool | n/a (server) | n/a | n/a | frontend bundle gate |

The project's own names (profiler, load runner, APM, cache wrapper, p95 target, slow-query log) are in `_extracted-idioms.md` and `_extracted-codebase.md § Performance`; recorded baselines are in `.claude/baselines/main/manifest.json` (`profile-endpoint`).
