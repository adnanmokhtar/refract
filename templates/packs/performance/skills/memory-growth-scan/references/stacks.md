# memory-growth-scan by stack

Read your framework's row and your ORM's row.

| Stack | Lives as long as the process | Bounded primitive | Count for the proof |
|---|---|---|---|
| Node, Express, Fastify | module scope, `app.locals`, decorators, clients made at boot. `req`, `res` and their listeners end | `lru-cache` with `max` (a `ttl` alone still grows without `ttlAutopurge`), `once`, `AbortSignal`, `stream.pipeline`, `await res.body?.cancel()` | `map.size`, `listenerCount`, `--detectOpenHandles`, heap after `global.gc()` |
| NestJS | fields of every default-scope provider, controller and gateway. `Scope.REQUEST` ends, and so does what depends on it | as Node; `AsyncLocalStorage`, one `@Interval` | as Node |
| Django, Flask, FastAPI, Celery | module globals and class attributes, per worker. `@cache` on a method also keeps `self` | `lru_cache(maxsize=N)`, `.iterator(chunk_size=)`, `await writer.drain()` | `tracemalloc` difference |
| Spring, JVM | singleton beans, statics, `ThreadLocal` in a pooled thread | Caffeine `maximumSize`, `finally { tl.remove() }`, try-with-resources | a size hook, `ThreadMXBean` |
| Go | package variables, goroutines that never return | `defer resp.Body.Close()`, `ctx` cancellation, a bounded channel | `runtime.NumGoroutine()`, `goleak` |
| Rails, Sidekiq | constants, `@@x`, class-level instance variables | `find_each`, `in_batches`, a bounded `MemoryStore` | `ObjectSpace.each_object(K).count` |
| Laravel | FPM: nothing. Octane and queue workers: statics and singletons | `chunkById`, `lazyById`, scoped bindings | `memory_get_usage()` over N jobs |
| ASP.NET Core | singletons, statics | `MemoryCacheOptions.SizeLimit`, scoped services | `dotnet-counters` heap size |

| ORM | §7 |
|---|---|
| MikroORM | keeps an identity map. `em.fork()` per job, `em.clear()` after each flush. Watch `allowGlobalContext: true` and a fork stored in a field |
| TypeORM, Prisma, Drizzle, Sequelize, Knex | no identity map: §7 does not apply |
| Django | `DEBUG = True` keeps every statement in `connection.queries`; `for x in qs.all()` keeps every row |
| SQLAlchemy | pending objects stay until flush or close: a session per batch, `yield_per` |
| Hibernate, JPA | `flush()` then `clear()` every N, or `StatelessSession` |
| ActiveRecord | `Model.all.each` loads the table: `find_each` |
| Eloquent | `DB::enableQueryLog()` in a worker keeps every query |
| EF Core | `ChangeTracker.Clear()`, `AsNoTracking()`, a context per batch |

§9 facts: the JVM's default maximum heap is a quarter of the memory it sees. Go: set `GOMEMLIMIT` 5 to 10% under the limit. Node's default depends on version and memory, so read it inside the image under the limit: `node -e "console.log(require('v8').getHeapStatistics().heap_size_limit / 2 ** 20)"`. Gunicorn `max_requests` is off by default. Octane restarts a worker after 500 requests. Go 1.23 and later collect an unstopped `time.Ticker`; a blocked goroutine is never collected.

Linters worth a run: golangci-lint `bodyclose`, `sqlclosecheck`, `rowserrcheck`; Ruff `B019`; Error Prone `ThreadLocalUsage`, `StreamResourceLeak`; staticcheck `SA6002`.
