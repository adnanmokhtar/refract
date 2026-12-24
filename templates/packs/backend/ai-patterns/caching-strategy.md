---
name: caching-strategy
description: "Pattern: Caching Strategy"
kind: ai-pattern
pack: backend
---

# Pattern: Caching

> **Hard rule:** each cached thing has one written way to go stale and a key that names its tenant and version. The cache only speeds up: it is never the truth, nor the only copy of anything.

**Not for** something you cannot say, in one sentence, when it becomes wrong. Name the read it helps and every write that must clear it before adding one.

- **Fill on a miss** is the default. Writing the cache with every write pays for keys nobody reads. Writing the cache first and the database later loses data.
- **Go stale by one of**: a lifetime; deletion on write (needs every key known); a version in the key; tags at a CDN. A lifetime always, as the net.
- **Key**: `tenant:42:products:<hash of filters>:v3`, built in one helper. Add user, role, language or currency when the answer depends on them.
- **Many misses at once**: only a call that joins them protects you. Go `singleflight`, `lru-cache` `fetch`, .NET `HybridCache` and Rails `race_condition_ttl` do; Django `get_or_set` and `IMemoryCache.GetOrCreate` do not. Vary lifetimes by about 10%.

```ts
const hit = await cache.get(key);
if (hit && hit.age <= TTL) return hit.value;
if (hit && hit.age <= TTL + GRACE) { void refreshOnce(key); return hit.value; }   // start it, then serve old
return refreshOnce(key);                                                          // joined with other misses
```

## What NOT to cache

A permission or token's validity, payment state, stock at checkout, live figures, entries over 1 MB. A session, counter or lock kept in Redis is not a cache: Redis is its home there, and it needs no copy elsewhere (PERF-6).

## Lifetimes to start from

Own profile 5 min · catalogue 1 h, far less with prices · settings 10 min · search 60 s · totals 5 min · translations until deploy · countries 24 h. Each is a guess at what the product tolerates: write the reason, or measure.

Watch hit rate per kind, evictions and memory. If the app dies with Redis, or a deploy rebuilds the cache, it has become a database: stop.

## Detectors

1 no lifetime or no memory limit · 2 a key without its tenant (or user, language) · 3 a costly entry with no joined miss · 4 something from the list above cached. Proof for 1–3: performance `caching-scan`.
