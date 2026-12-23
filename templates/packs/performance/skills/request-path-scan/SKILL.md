---
name: request-path-scan
description: "Use when asked why requests are slow, whether a service survives load, or what breaks when a second replica is added. Finds awaits in series, uncapped fan-out, a remote call per item, blocking or CPU work on the event loop, clients built per call, missing timeouts and load shedding, and sessions, limits, files, schedules, broadcasts or jobs held in one process."
kind: skill
pack: performance
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: request-path-scan

A fault here makes a request wait, holds the server while it works, or works on one replica and breaks on two. A finding needs four things, each with its line:
1. A production path reaches it: route, resolver, consumer, schedule. Boot code, tests and one-off scripts do not count.
2. The condition grows or happens: N, payload, traffic, a slow dependency, or more than one replica or process. One replica by design: latent, a hardening note.
3. Nothing on the path stops it. Open the caller, client factory, config, proxy and shared store; never assume one.
4. The code and config show it end to end. No harness is no reason to drop it: say "cost not measured".

## Search

With Bash, from the repo root: `bash <skill dir>/scripts/request-path-scan.sh [server root ...]`. Groups carry the section numbers below. A hit is a place to read. `NOT-RUN` means nobody looked. Many hits: read public, list, search, export and webhook paths first, and say what is left.
Without Bash, or with about 40 files or fewer: read every file and put each section's question to it. Search words per section are in the stack page.
Wrappers hide callees: follow each to the wire. §12 to §16 and §20 to §24 are faults of absence: a quiet search proves nothing.

Open `references/<stack>.md` for the stack found: [node](references/node.md), [python](references/python.md), [go](references/go.md), [jvm](references/jvm.md), [dotnet](references/dotnet.md), [ruby](references/ruby.md), [php](references/php.md). Open [deep-checks](references/deep-checks.md) for a candidate that stays undecided, or for who owns a class.

## Request path

### 1. Sequential awaits of independent I/O
Medium. The second `await` uses neither the result nor the effect of the first. Safe: one transaction or connection, required order. Proof V25.

### 2. Unbounded fan-out
High. `Promise.all(list.map`, `gather(*`, a goroutine per item, over data-sized input. Safe: a limiter, fixed chunks, a validated maximum, about 10 constants. V26.

### 3. Network N+1
High on lists. An outbound, cache or SDK call per element where a batch, `MGET` or pipeline exists. Database calls: `n-plus-one-scan`. V27.

### 4. Blocking I/O on the event loop or async runtime
High; critical for a network call. `*Sync(`, `requests` in `async def`, `.block()`, `.Result`. Safe: boot, thread per request. V28.

### 5. CPU-heavy work on the request thread
High. Hashing, compression, big JSON, image or sort work that grows with input. Safe: a worker pool or queue. V28.

### 6. Full buffering; payload and serialization cost
High for uploads. The whole body is held before any byte cap; no compression in app or proxy. V29.

### 7. Client, agent or pool built per call
Medium. A constructor inside a called function, so each call opens a connection. Safe: module scope, a singleton's constructor. V30.

### 8. Built per call: regex, validator, template, serializer
Low; medium on a hot path. V31.

### 9. Eager or synchronous logging in the hot path
Low. Arguments formatted while the level is off; `console.log`. V31.

### 10. Lock held across I/O, or one hot global lock
High. Requests queue behind one lock during a remote call. V26.

### 11. Super-linear work on request-sized input
High. `includes`, `find`, a copy or a sort inside a loop, both sides growing. Safe: Set, Map, small constant. V35.

## Overload

### 12. Outbound call with no timeout, no total deadline or no propagated deadline
Critical on a request path. Follow the client to its factory and any outer signal. Many libraries default to none; per-phase timeouts are no total. V34.

### 13. Inbound server timeouts and limits
Critical when public. Keep-alive must outlast the proxy's idle time at every hop, the header timeout must exceed it, bodies need a limit. V45.

### 14. No admission control, load shedding or bulkhead
High when a queue on the path has no bound. Shedding absent everywhere: hardening, unless anyone can trigger §5 or §6. V46.

### 15. Health probe that checks a shared dependency
High. Liveness reaches the database or cache, so one blip restarts every pod. Safe: readiness only. V47.

## Second replica

### 16. Session or auth state in one process
High. Memory or file sessions, a signing key made at boot, reliance on stickiness. Safe: a shared store, signed tokens with a shared key. V36.

### 17. Process-local state used as truth
High. A Map, embedded SQLite, id counter or "instance 0" that others must agree with. Safe: fixed reference data. V37.

### 18. Limiter, quota, dedupe set or lock held per replica
High. The real limit is limit × replicas, hand-rolled classes included. A lease guarding correctness needs a fencing token checked at the write. V38.

### 19. Local filesystem for uploads or generated files
High. Written here, read by a later request. Safe: object storage, scratch used within the request. V39.

### 20. Once-per-fleet work run per replica
Critical with side effects. A schedule or migration in every process. Safe: a lock taken before the FIRST effect, one runner. An effect ahead of the lock is a finding. V40.

### 21. Broadcast that reaches one replica
High. Sockets, SSE or subscriptions with no shared adapter. V41.

### 22. Durable work held in process memory
Critical for money and messages. Not awaited, `setTimeout` retries, in-process tasks. Safe: a queue, an outbox, or loss accepted in writing. V42.

## Queues

### 23. Worker concurrency, prefetch, partitions and the autoscaling signal
Medium. Workers < arrival rate × service time, prefetch unlimited, consumers above partitions, CPU scaling on waiting work. Rate unknown: Unconfirmed. V43.

### 24. Redelivered jobs
Critical with side effects. No atomic reserve, a lock or visibility shorter than the work, no backoff, no dead-letter queue. V44. `messaging-scan` (distributed-systems) grades it when installed.

## Prove and refute

V numbers are tests in [`proof-oracles.md`](../../../../snippets/proof-oracles.md): each must fail before the fix. Time only ranks a finding; it never decides that one exists. Never run a kill, fault or two-replica test against production. Read [`precedents/performance.md`](../../../../snippets/precedents/performance.md) by number only when one decides the row.
Up one severity: public entry, or N the user controls. Down one: a proven cache in front, a validated cap.
Do not propose sticky sessions, more replicas, a bigger pool, or a cache over a per-item call: remove the cause.

Fixing one: [fixes](references/fixes.md).

## Output

```
- <SEVERITY> <path:line>: §<n> <what is wrong> → <what it causes, with N or replicas cited> → <fix> [measured | ESTIMATED | cost not measured]
Unconfirmed: same line + the setting to read or probe to run
Coverage: §1 found 2 · §2 looked, none · … · §24 N/A (no queue)
```

Name all 24 sections. A finding owned by another pack is still printed, with `owner: <pack>` after the path. `NOT-RUN` groups you did not read by hand are `blocked`, never "none".
