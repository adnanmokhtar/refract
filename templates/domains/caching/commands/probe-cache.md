---
description: "Audits a cache: one user sees another's data, stale data after a save, a database flooded when an entry expires, what happens when the cache is down. Read-only; ends with a verdict."
allowed-tools: [Read, Write, Grep, Glob, Bash]
---

# /probe-cache [entity, file or key | whole repo]

Can a cached value reach the wrong person, stay wrong, or bring the source down? Reads code only. It never writes, clears or lists keys; `TTL <key>` on a local or test server is the most it asks.

Find every cache: the shared client, memory maps and memoisers in the server, framework caches (`unstable_cache`, `"use cache"`, `@Cacheable`, `Rails.cache`), response headers, CDN rules. None found: say so, never "safe". Put `.claude/lenses/caching-review.md` to each cached value, then for each:

- **Two lists**: what the loader's result depends on, and what is in the key. In the first and not in the second is a leak or a wrong answer.
- **Every place that changes the record** (services, jobs, imports, admin, migrations, raw SQL) beside the clears. One without a clear is a finding.
- **Three moments**: a read that started before a save and stores after it; the hot key expiring under a hundred requests; the cache not answering at all.

What refutes: a prefix added inside the client, a clear in an event handler or ORM hook, a value that is the same for everyone. In doubt it stays, as `Unconfirmed`, as does a key part you could not follow.

## Report

```
## /probe-cache: <NO-GO | GO-UNVERIFIED (<n>) | GO>   <values read> of <values found>
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <value>  <who sees what wrong, for how long>
  Fix: <in the project's own helper>. Verify: <a test with two readers, or read, save, read>
Unconfirmed: <path:line>  <open link> · <what settles it>
| Value | Key | Depends on, not in key | Ends after | Cleared by | One loader | Cache down |
## What to do next
```

Write a key as the code builds it. Leaks between people first; every finding has its own line. An open leak is **NO-GO**. A cache you could not read makes **GO-UNVERIFIED (n)**. Neither: **GO**.
