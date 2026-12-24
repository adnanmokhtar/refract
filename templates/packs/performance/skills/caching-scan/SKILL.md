---
name: caching-scan
description: "Use when asked to check a cache, why data is stale, why one user sees another's data, or what happens when the cache is down. Finds entries that never expire, stampedes, keys missing the tenant, user, role or locale, writes that never clear the cache, failures cached as data, wrong Cache-Control or Vary, cache writes before commit, and clients that wait forever."
kind: skill
pack: performance
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: caching-scan

A cache is a second copy of the truth. A fault here serves the wrong copy, an old copy, or stops the request when the copy is unavailable.

**First, sort every key family.** A **cache entry** is derived and safe to drop. **State** is the truth itself: a lock, lease, cursor, limit window, one-time code, idempotency record, job, session. State is out of §1 to §5 and §7; one line closes it. §8 covers both.

**Then list every path that writes the cached data**: commands, admin, imports, bulk updates, jobs, raw SQL, migrations, other services. §4 is judged against that list.

A finding names the read or write line, what the key holds, the entry point, and the missing control.

## Search

With Bash, from the repo root: `bash <skill dir>/scripts/caching-scan.sh [server root ...]`. Groups carry the section numbers below. A hit is a place to read. `NOT-RUN` means nobody looked.
Without Bash, or with about 40 files or fewer: read every file and put each section's question to it. Search `redis`, `cache.`, `.set(`, `.del(`, `@Cacheable`, `CacheInterceptor`, `Cache-Control`.
The search cannot see three things, so read for them:
- The wrapper. It may build the key and add the expiry inside. Read each once, then judge its callers together.
- A write path that is absent from the clear list. That absence is §4.
- A factory that sets the client's options elsewhere.

Expiry units, default keys and single-flight helpers differ by library: open [stacks](references/stacks.md) for the one in use.

## Adapt to the codebase
Read the cache library, its version and the store's own settings before judging: expiry unit, default key, memory limit and eviction policy. A key with no expiry is never evicted under a `volatile-*` policy.

## Sections

### 1. Entry that never expires
Medium; high for permissions and prices. A two-argument `set`, `timeout=None`, `rememberForever`, `ttl: 0`, or the wrong unit (ms or s). Safe: an immutable or versioned key; proven clearing on every write path. Proof: change the source by a path that does not clear, pass the staleness limit, read again.

### 2. Stampede
Critical for a hot key in front of the database; else medium. Get, compute, set with nothing that joins concurrent misses; many keys written with one expiry. Does the origin survive one miss per replica? Safe: an in-flight map, single flight, a lock, early refresh, jitter; a cold key with a cheap origin. Proof V33: clear it, send 100 at once, count origin calls.

### 3. Key defects
Critical when another tenant or user can read it (`owner: security`, still printed). Is any field of the value scoped by tenant, user, role, locale, currency or a filter that the key lacks? Response caches keyed by URL on a signed-in route, a fixed ORM cache id, a method cache that reads the user from context. The other way round: a timestamp or request id in the key, so it never hits. Safe: data that is truly global; one cache per tenant. Proof V33: fill as A, read as B.

### 4. Invalidation gaps after writes
High; critical for permissions. A write path that never clears; a clear before the commit or inside the transaction, so a reader puts the old value back; a clear that reaches one process only; an older event that overwrites a newer value. Safe: clear after commit on every path, a version in the key, staleness within a written limit. Proof: write, then read, through each path.

### 5. Failures cached as data
Medium; high when an outage is cached. A `null`, error or empty list written with the normal expiry; `if (!cached)` on a value that may be 0, '' or false; a hot not-found lookup that always reaches the origin. Safe: successes only, a short tagged negative entry. Proof: fail the origin once, restore, read.

### 6. HTTP caching headers
Medium; high when a shared cache can serve one user's response to another. Hashed assets with no long `max-age`, public reads with no `Cache-Control` or `ETag`, a body that depends on a header not in `Vary`, a private response marked `public`. Check what the proxy adds. Proof: assert the headers on the real route.

### 7. Cache-aside vs write-through mismatch
High. Filled from the request body instead of the stored row; written before commit or inside a transaction that can roll back; filled from a replica that lags; two strategies in one family. Safe: write, commit, then clear, or set from the stored row. Proof: fail between the cache write and the commit.

### 8. The cache as a dependency
High; critical for `KEYS *` or `FLUSHALL` on a request path. No command timeout, commands queued while disconnected (`maxRetriesPerRequest: null`), no fallback on error, whole-collection reads that grow. Is it the same connection the queue worker needs? Can the origin take every miss after a flush? Safe: a request-path client with a command timeout, an error treated as a miss. Proof V34: a store that accepts and never answers.

## Prove and refute

Tests are in [`proof-oracles.md`](../../../../snippets/proof-oracles.md); each must fail before the fix. With no harness, keep the row and say so.
"There is a cache in front" clears nothing until its key, hit ratio and miss path are read. A short-lived local copy over a shared one is design when the staleness is written down.
Never fix a wrong value with a longer expiry, a bigger cache or another cache: fix the key, the clearing, the order or the failure path. A new cache is designed by `@caching-architect`.

Other owners: no size cap in a process is `memory-growth-scan` §1; a process-local cache across replicas is `request-path-scan` §17; private responses are `data-exposure-scan` and tenant reads `@tenant-isolation-reviewer` (security), when installed.

Fixing one: [fixes](references/fixes.md).

## Output

```
- <SEVERITY> <path:line>: §<n> <key family, what it holds, what is missing> → <who gets what wrong> → <fix> [measured | ESTIMATED | cost not measured]
Unconfirmed: same line + the setting to read or probe to run
Coverage: families <n> cache, <n> state · §1 found 1 · §2 looked, none · … · §8 N/A (<reason>)
```

Name all 8 sections. `NOT-RUN` groups you did not read by hand are `blocked`, never "none".
