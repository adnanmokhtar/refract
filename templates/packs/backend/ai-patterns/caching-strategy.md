---
name: caching-strategy
description: "Whether to cache a read, how its entry goes stale, what its key names, and what is never cached. Open it before adding a cache. For checking one that exists: caching-scan."
kind: ai-pattern
pack: backend
---

# Pattern: Caching

> **Hard rule:** each cached thing has one written way to go stale and a key that names its tenant and version. The cache only speeds up: it is never the truth, nor the only copy of anything.

**Not for** something you cannot say, in one sentence, when it becomes wrong. Name the read it helps and every write that must clear it before adding one.

- **Fill on a miss** is the default. Writing the cache first and the database later loses data.
- **Go stale by one of**: a lifetime; deletion on write, after the commit (needs every key known); a version in the key; tags at a CDN. A lifetime always, as the net, varied by about 10%.
- **Key**: `tenant:42:products:<hash of filters>:v3`, built in one helper. Add user, role, language or currency when the answer depends on them.
- **Many misses at once**: only a call that joins them protects you. Go `singleflight`, `lru-cache` `fetch`, .NET `HybridCache` and Rails `race_condition_ttl` do; Django `get_or_set` and `IMemoryCache.GetOrCreate` do not.
- **Serve old, refresh once**: past its lifetime but inside a grace period, start the joined refresh, then return the old value.

## What NOT to cache

A permission or token's validity, payment state, stock at checkout, live figures, entries over 1 MB. A session, counter or lock kept in Redis is not a cache: Redis is its home there, and it needs no copy elsewhere (PERF-6).

A lifetime is a guess at what the product tolerates: write the reason beside it, or measure. Watch hit rate per kind, evictions and memory. If the app dies with Redis, or a deploy rebuilds the cache, it has become a database: stop. Proof: performance `caching-scan`.
