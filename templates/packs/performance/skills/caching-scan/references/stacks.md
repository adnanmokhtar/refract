# caching-scan by library

| Library | Expiry | Joins concurrent misses | Clears | The trap |
|---|---|---|---|---|
| NestJS cache-manager | `set(k, v, ttl)` in **milliseconds** | nothing built in | `del(k)` | `CacheInterceptor` keys by URL: on a signed-in route every user shares one entry unless `trackBy` adds the user. The default store is in-process |
| ioredis, node-redis | `'EX', seconds`; `{ EX: seconds }`; two arguments never expire | `SET k v NX PX` as a lock | `del`, `unlink` | ioredis queues commands while disconnected. `maxRetriesPerRequest: null` (BullMQ needs it on worker connections) waits forever: never share that client with requests |
| lru-cache | `ttl` in ms, plus `max` | `fetch()` with `fetchMethod` | `delete` | `get` then `set` does not join |
| MikroORM result cache | `cache: ms` or `[key, ms]`; default 1 s | none | `em.clearCache(key)` | with `[key, ms]`, two filters under one key share an entry; writes do not clear it |
| TypeORM query cache | `cache: ms`, `{ id, milliseconds }` | none | by id | a fixed `id` ignores the parameters |
| Prisma, Drizzle, Sequelize, Knex | none of their own | | | the wrapper around the call is the cache |
| Django | `timeout` in s, default 300, `None` never | `get_or_set` takes no lock; dogpile.cache does | `transaction.on_commit(lambda: cache.delete(k))` | locmem is per process. `cache_page` keys by URL and `Vary`: token auth needs `vary_on_headers("Authorization")` |
| dogpile.cache | `expiration_time` | `get_or_create` | `delete` | a function that reads the user but does not take it |
| Spring, Caffeine | `expireAfterWrite`; Redis `entryTtl` | `@Cacheable(sync = true)`, `refreshAfterWrite` | `@CacheEvict`, after commit | the default key is the arguments: a method that reads the user from the security context gives everyone one answer |
| Hibernate second level | per region | | by Hibernate only | never sees writes made outside Hibernate |
| Rails | `expires_in:` | `race_condition_ttl` | `cache_key_with_version`, `after_commit` | `:memory_store` is per process |
| Laravel | `Cache::put($k, $v, $s)`; `forever` never | `Cache::flexible`, `Cache::lock` | `Cache::forget`, tags | `array` or `file` store on several hosts |
| go-redis, go-cache | last argument; `0` or `NoExpiration` never | `singleflight` | `Del` | a single-flight key with no tenant joins two tenants |
| .NET | entry options | `HybridCache` joins per instance; `GetOrCreateAsync` does not | `Remove`, tags | `AddMemoryCache` on several instances |
| Next.js | `revalidate` | | `revalidateTag` | `unstable_cache` and `'use cache'`: the key must hold the user when the data does |

Redis itself: `maxmemory 0` means no limit on 64-bit. `volatile-*` policies evict nothing when no key has an expiry. `SCAN`, not `KEYS`. Timeouts: ioredis `commandTimeout`, redis-py `socket_timeout`, go-redis `ReadTimeout`.
Headers: hashed assets `public, max-age=31536000, immutable`; HTML `no-cache` with an `ETag`; signed-in responses `private, no-store`.
