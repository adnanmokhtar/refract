---
description: "Use when asked to audit, review or check a cache: one user sees another's data, stale data after a save, a database flooded when an entry expires, what happens when the cache is down. Read-only; ends with a verdict."
allowed-tools: [Read, Write, Grep, Glob, Bash]
---

# /probe-cache [entity, file or key | whole repo]

Can a cached value reach the wrong person, stay wrong, or bring the source down? Reads code only. It never writes, clears or lists keys; `TTL <key>` on a local or test server is the most it asks.

## How to run

1. **Find every cache**: the shared client, memory maps and memoisers in the server, framework caches (`unstable_cache`, `"use cache"`, `@Cacheable`, `Rails.cache`), response headers, CDN rules. `rg -n "redis|memcache|lru|cache|memoiz|setex|s-maxage|Cache-Control|revalidate"`. None found: say so, never "safe".
2. **Read those files whole, freely, first**, with the loader behind each read and every write to the same record. Note everything wrong, of any kind, with `path:line`.
3. Then put every question of `.claude/lenses/caching-review.md` to each cached value in turn.
4. **Compare two lists** for each value: what the loader's result depends on (tenant, role, language, flags, date, filters), and what is in the key. In the first and not in the second is a leak or a wrong answer. Then list every place that changes the record (services, jobs, imports, admin, migrations, raw SQL) beside the clears; one without a clear is a finding.
5. **Play three moments**: a read that started before a save and stores after it; the hot key expiring under a hundred requests; the cache not answering at all.
6. **Refute**: a key prefix added inside the client, a clear in an event handler or ORM hook, a value that is the same for everyone. Drop a note only when you can quote what makes it right. In doubt it stays, as `Unconfirmed`.
7. Print everything that stands, then ask once more: what else is wrong that no question named?

## Report

```
## /probe-cache: <NO-GO | GO-UNVERIFIED (<n>) | GO>   <values read> of <values found>

<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <value>  <who sees what wrong, for how long>
  Fix: <in the project's own helper>. Verify: <a test with two readers, or read, save, read>
Unconfirmed: <path:line>  <open link> · <what settles it>

| Value | Key | Depends on, not in key | Ends after | Cleared by | One loader | Cache down |

## What to do next
```

- Write a key as the code builds it. A part you could not follow is `Unconfirmed`, never assumed.
- Leaks between people first. Every finding has its own line.
- An open leak is **NO-GO**. A cache you could not read makes **GO-UNVERIFIED (n)**.
