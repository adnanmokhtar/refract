---
name: memory-growth-scan
description: "Use when asked why server memory climbs, why a process restarts or is killed for memory, or to check for leaks before release. Finds maps and memoisers keyed by request data with no cap, listeners and timers never removed, request state on singletons, unclosed streams, buffers behind a slow consumer, sessions never cleared, limits that do not fit; or hunts a live leak with heap snapshots and a soak."
kind: skill
pack: performance
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: memory-growth-scan

A fault here is memory that grows with traffic until the process dies. A restart hides it. A finding needs three things, each with its line:
1. **It outlives the request**: module or package scope, a static, a field of a singleton, a long-lived emitter or client, or a closure one of those keeps.
2. **A production path adds to it per distinct input**: an entry, a callback, a timer, bytes.
3. **Nothing bounds it**: no size cap or eviction, no removal on every way out (close, error, abort), no scope that ends, no cap on what waits for a slower consumer.

The key decides, not the container. Currencies, statuses and languages are a fixed set: fine. User, session, URL, IP and row ids grow: "as many as there are products" is a table that grows, not a bound. An expiry alone is no cap, since entries can arrive faster than they leave.

## Search

With Bash, from the repo root: `bash <skill dir>/scripts/memory-growth-scan.sh [server root ...]`. Groups carry the section numbers below. A hit is a place to read. `NOT-RUN` means nobody looked. Point it at server code only.
Without Bash, or with about 40 files or fewer: read every file and put each section's question to it.
The search cannot see three things, so read for them:
- A container exported and written, or swept, from another file. Read its importers.
- What a stored callback holds: `registry.set(id, () => send(req))` keeps the request.
- A drain that fails. A batch put back on failure grows for as long as the target is down.

Open [stacks](references/stacks.md) for what lives as long as the process in this framework, its bounded primitive and what to count.

## Sections

### 1. Unbounded process-lifetime container
High; critical when keyed per request. Look for `new Map()`, `[]`, `{}` at module or class level, `lru_cache(maxsize=None)`, `memoize(`, a cache with no `max`, a metric label holding an id, email or raw URL (a series per value, kept forever). Is an entry removed on every path, or only the happy one? Safe: a size cap with eviction, a `WeakMap` on request objects, an in-flight map cleared when the load settles. Proof V32: 1,000 then 10,000 distinct keys, size stays at the cap.

### 2. Listener or subscription never removed
High. `.on(`, `.subscribe(`, `addEventListener` per request or connection, on an emitter that lives longer: a module bus, a shared client, `process`. A raised `setMaxListeners` is a tell. Safe: the emitter dies with the request, `once`, an abort signal, removal on close and on error. Proof: listener count back to its start after N connections.

### 3. Work that outlives its owner
High. `setInterval`, a timer, thread, scheduler or goroutine started per request or connection. What stops it, on every exit? Safe: one started at boot, cleared on close, `ctx.Done()`. Proof: handle or goroutine count back to its start.

### 4. Request state retained by a long-lived object
High; critical when another user can read it (then `owner: security` too). `this.currentUser = req.user` on a singleton, a stored closure over `req`, a `ThreadLocal` with no `remove()`. Safe: an argument, `AsyncLocalStorage`, a request-scoped provider. Proof: two users at once, neither sees the other.

### 5. Handles never released
High. `if (!res.ok) throw` before the body is read or cancelled, `.pipe(` with no error path, no `Body.Close()`, `open(` outside a closing block. Check the error and timeout exits, not only the good one. Safe: `pipeline`, `with`, `defer`, try-with-resources. Proof V30.

### 6. Buffers that grow while a consumer lags
High when a peer or an outage sets the pace; else medium. `write()` whose `false` is ignored, `writer.write` with no `drain`, a batch, backlog or retry list with no cap. Read the failure path of every drain. Safe: `pipeline`, waiting for `drain`, a cap that drops and counts or blocks, a durable queue. Proof V29: a sink that reads slowly or fails; buffered bytes stay at the cap.

### 7. Unit of work, session or query log carried across a batch
High in jobs over growing tables. One entity manager, session or context for every chunk; a query log left on. Does this ORM keep an identity map at all? Safe: fork, clear or a new session per batch. Proof: heap flat over batches 1, 5 and 10.

### 8. Per-request allocation churn on a hot path
Low; medium when a profile shows the path hot. `JSON.parse(JSON.stringify(`, `structuredClone(`, `cloneDeep(`, `[...acc, x]` in a reduce, an index rebuilt per call from data that rarely changes. The time cost of copying the accumulator is `complexity-scan` §2 (algorithms), when installed.

### 9. Memory limits that do not fit
Medium; high when kills are seen. Work out: processes per container × (heap cap + native memory) against the container limit. No heap cap set, a cap at or above the limit, too many workers. `max_requests`, `max_memory_restart` and the like mean someone saw growth: look harder at §1 to §7.

## Prove and refute

Tests are in [`proof-oracles.md`](../../../../snippets/proof-oracles.md): use distinct inputs, force a collection, compare batches. Each must fail before the fix. With no harness, keep the row and say so. One snapshot or a heap that levels off after warm-up proves nothing. Time to run out is `ESTIMATED` (bytes per entry × new keys per hour) and only ranks. What a test cannot isolate, or a process that climbs with no suspect: heap snapshots and a soak, in [live-hunt](references/live-hunt.md).
Drop it when: the object dies with the request; it is registered once at boot; the process handles one request (PHP-FPM, serverless, except module scope kept warm).
Never fix it with a bigger limit, a restart or a recycle setting: bound the growth.

Other owners: a body held whole is `request-path-scan` §6; a map other replicas must agree with is its §16 to §18; expiry and keys are `caching-scan`; database cursors are `connection-config-scan` (database), or §5 without it.

Fixing one: [fixes](references/fixes.md).

## Output

```
- <SEVERITY> <path:line>: §<n> <what grows>, keyed by <what>, <why nothing bounds it> → <effect> → <fix> [measured | ESTIMATED | cost not measured]
Unconfirmed: same line + the probe that settles it
Coverage: §1 found 1 · §2 looked, none · … · §9 N/A (<reason>)
```

The path is the line that declares or adds to the growing thing. Name all 9 sections. `NOT-RUN` groups you did not read by hand are `blocked`, never "none".
