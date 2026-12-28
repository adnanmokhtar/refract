---
name: caching-scan
description: "Finds cache faults: entries that never expire, stampedes, keys missing the tenant, user, role or locale, writes that never clear, failures cached as data, wrong Cache-Control or Vary. For stale data, one user seeing another's data, or a cache down."
kind: skill
pack: performance
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: caching-scan

A fault here serves the wrong copy, an old copy, or stops the request when the copy is unavailable.

**First, sort every key family.** A **cache entry** is derived and safe to drop. **State** is the truth itself: a lock, lease, cursor, limit window, one-time code, idempotency record, job, session. State is out of §1 to §5 and §7; one line closes it. §8 covers both.

**Then list every path that writes the cached data**: commands, admin, imports, bulk updates, jobs, raw SQL, migrations, other services. §4 is judged against that list.

About 40 files or fewer, or no Bash: read every file and put each section to it. Larger, from the repo root: `bash <skill dir>/scripts/caching-scan.sh [server root ...]`; its groups carry the section numbers, `NOT-RUN` means nobody looked. It cannot see the wrapper that builds the key and adds the expiry inside (read each once, then judge its callers together), a write path absent from the clear list, or a factory that sets the client's options elsewhere.

Expiry unit, default key and single-flight helper differ by library: [stacks](references/stacks.md). Read the store's own settings too: a key with no expiry is never evicted under a `volatile-*` policy.

A finding names the read or write line, what the key holds, the entry point, and the missing control.

## Sections

1. **Entry that never expires** (medium; high for permissions and prices): a two-argument `set`, `timeout=None`, `ttl: 0`, or the wrong unit (ms or s). Safe: an immutable or versioned key; proven clearing on every write path.
2. **Stampede** (critical for a hot key in front of the database; else medium): nothing joins concurrent misses, or many keys written with one expiry. Does the origin survive one miss per replica? Safe: single flight, a lock, early refresh, jitter; a cold key with a cheap origin.
3. **Key defects** (critical when another tenant or user can read it: `owner: security`, still printed). Is any field of the value scoped by tenant, user, role, locale, currency or a filter that the key lacks? Look at response caches keyed by URL on a signed-in route, a fixed ORM cache id, a method cache that reads the user from context. The other way round: a timestamp or request id in the key, so it never hits. Safe: data that is truly global; one cache per tenant.
4. **Invalidation gaps after writes** (high; critical for permissions): a write path that never clears; a clear before the commit or inside the transaction, so a reader puts the old value back; a clear that reaches one process only; an older event that overwrites a newer value. Safe: clear after commit on every path, a version in the key, staleness within a written limit.
5. **Failures cached as data** (medium; high when an outage is cached): a `null`, error or empty list with the normal expiry; `if (!cached)` on a value that may be 0, '' or false; a hot not-found lookup that always reaches the origin. Safe: a short tagged negative entry.
6. **HTTP caching headers** (medium; high when a shared cache can serve one user's response to another): a body that depends on a header not in `Vary`, a private response marked `public`, hashed assets with no long `max-age`, public reads with no `Cache-Control` or `ETag`. Check what the proxy adds.
7. **Cache-aside vs write-through mismatch** (high): filled from the request body instead of the stored row; written before commit; filled from a replica that lags; two strategies in one family. Safe: write, commit, then clear, or set from the stored row.
8. **The cache as a dependency** (high; critical for `KEYS *` or `FLUSHALL` on a request path): no command timeout, commands queued while disconnected (`maxRetriesPerRequest: null`), no fallback on error, whole-collection reads that grow. Is it the same connection the queue worker needs? Can the origin take every miss after a flush? Safe: a request-path client with a command timeout, an error treated as a miss.

## Prove and refute

The test per section, its fix and what else to measure: [fixes](references/fixes.md). Each must fail before the fix. With no harness, keep the row and say so.
"There is a cache in front" clears nothing until its key, hit ratio and miss path are read. A short-lived local copy over a shared one is design when the staleness is written down.
Never fix a wrong value with a longer expiry, a bigger cache or another cache. A new cache is designed by `@caching-architect`.

Other owners: no size cap in a process is `memory-growth-scan` §1; a process-local cache across replicas is `request-path-scan` §17; private responses are `data-exposure-scan` and tenant reads `@tenant-isolation-reviewer` (security), when installed.

## Output

```
- <SEVERITY> <path:line>: §<n> <key family, what it holds, what is missing> → <who gets what wrong> → <fix> [measured | ESTIMATED | cost not measured]
Unconfirmed: same line + the setting to read or probe to run
Coverage: families <n> cache, <n> state · §1 found 1 · §2 looked, none · … · §8 N/A (<reason>)
```

Name all 8 sections. `NOT-RUN` groups you did not read by hand are `blocked`, never "none".
