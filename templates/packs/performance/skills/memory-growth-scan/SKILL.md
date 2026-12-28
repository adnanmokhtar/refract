---
name: memory-growth-scan
description: "Finds what makes server memory climb until the process restarts or is killed: maps keyed by request data with no cap, listeners and timers never removed, unclosed streams, buffers behind a slow consumer, limits that do not fit. Hunts a live leak."
kind: skill
pack: performance
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: memory-growth-scan

Memory that grows with traffic until the process dies; a restart hides it. A finding needs three things, each with its line:
1. **It outlives the request**: module or package scope, a static, a field of a singleton, a long-lived emitter or client, or a closure one of those keeps.
2. **A production path adds to it per distinct input**: an entry, a callback, a timer, bytes.
3. **Nothing bounds it**: no size cap or eviction, no removal on every way out (close, error, abort), no scope that ends, no cap on what waits for a slower consumer.

The key decides, not the container. Currencies, statuses and languages are a fixed set: fine. User, session, URL, IP and row ids grow: "as many as there are products" is a table that grows, not a bound. An expiry alone is no cap, since entries can arrive faster than they leave.

About 40 files or fewer, or no Bash: read every file and put each section to it. Larger, from the repo root: `bash <skill dir>/scripts/memory-growth-scan.sh [server root ...]`, server code only; its groups carry the section numbers, `NOT-RUN` means nobody looked. It cannot see:
- a container exported and written, or swept, from another file: read its importers;
- what a stored callback holds: `registry.set(id, () => send(req))` keeps the request;
- a drain that fails: a batch put back on failure grows for as long as the target is down.

What lives as long as the process in this framework, its bounded primitive and what to count: [stacks](references/stacks.md).

## Sections

1. **Unbounded process-lifetime container** (high; critical when keyed per request): a module or class-level map or array, `lru_cache(maxsize=None)`, a cache with no `max`, a metric label holding an id, email or raw URL (a series per value, kept forever). Is an entry removed on every path, or only the happy one? Safe: a size cap with eviction, a `WeakMap` on request objects, an in-flight map cleared when the load settles.
2. **Listener or subscription never removed** (high), per request or connection, on an emitter that lives longer: a module bus, a shared client, `process`. A raised `setMaxListeners` is a tell. Safe: the emitter dies with the request, `once`, an abort signal, removal on close **and** on error.
3. **Work that outlives its owner** (high): an interval, timer, thread or goroutine per request or connection. What stops it, on every exit?
4. **Request state retained by a long-lived object** (high; critical when another user can read it, then `owner: security` too): `this.currentUser = req.user` on a singleton, a stored closure over `req`, a `ThreadLocal` with no `remove()`.
5. **Handles never released** (high): `if (!res.ok) throw` before the body is read or cancelled, `.pipe(` with no error path, no `Body.Close()`. Check the error and timeout exits, not only the good one.
6. **Buffers that grow while a consumer lags** (high when a peer or an outage sets the pace; else medium): `write()` whose `false` is ignored, a batch, backlog or retry list with no cap. Read the failure path of every drain. Safe: `pipeline`, a cap that drops and counts or blocks, a durable queue.
7. **Unit of work, session or query log carried across a batch** (high in jobs over growing tables). Does this ORM keep an identity map at all? Safe: fork, clear or a new session per batch.
8. **Per-request allocation churn on a hot path** (low; medium when a profile shows it hot): deep clones, `[...acc, x]` in a reduce, an index rebuilt per call from data that rarely changes. The time cost of copying the accumulator is `complexity-scan` §2 (algorithms), when installed.
9. **Memory limits that do not fit** (medium; high when kills are seen): processes per container × (heap cap + native memory) against the container limit. `max_requests`, `max_memory_restart` and the like mean someone saw growth: look harder at §1 to §7.

## Prove and refute

The test per section, its fix and what else to measure: [fixes](references/fixes.md). Use distinct inputs, force a collection, compare batches; each must fail before the fix. With no harness, keep the row and say so. One snapshot, or a heap that levels off after warm-up, proves nothing. Time to run out is `ESTIMATED` (bytes per entry × new keys per hour) and only ranks. A process that climbs with no suspect: heap snapshots and a soak, in [live-hunt](references/live-hunt.md).
Drop it when the object dies with the request, it is registered once at boot, or the process handles one request (PHP-FPM, serverless, except module scope kept warm).
Never fix it with a bigger limit, a restart or a recycle setting: bound the growth.

Other owners: a body held whole is `request-path-scan` §6; a map other replicas must agree with is its §16 to §18; expiry and keys are `caching-scan`; database cursors are `connection-config-scan` (database), or §5 without it.

## Output

```
- <SEVERITY> <path:line>: §<n> <what grows>, keyed by <what>, <why nothing bounds it> → <effect> → <fix> [measured | ESTIMATED | cost not measured]
Unconfirmed: same line + the probe that settles it
Coverage: §1 found 1 · §2 looked, none · … · §9 N/A (<reason>)
```

The path is the line that declares or adds to the growing thing. Name all 9 sections. `NOT-RUN` groups you did not read by hand are `blocked`, never "none".
