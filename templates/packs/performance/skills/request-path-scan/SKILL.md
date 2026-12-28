---
name: request-path-scan
description: "Finds why requests are slow, fail under load or break on a second replica: awaits in series, uncapped fan-out, blocked event loops, missing timeouts, sessions, limits, files, schedules or jobs held in one process. Memory: memory-growth-scan."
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

About 40 files or fewer, or no Bash: read every file and put each section to it. Larger, from the repo root: `bash <skill dir>/scripts/request-path-scan.sh [server root ...]`; its groups carry the section numbers, `NOT-RUN` means nobody looked. Many hits: public, list, search, export and webhook paths first, and say what is left.
Wrappers hide callees: follow each to the wire. §12 to §16 and §20 to §24 are faults of absence: a quiet search proves nothing.

Open the page of the stack found, for its search words, good shape and defaults: [node](references/node.md), [python](references/python.md), [go](references/go.md), [jvm](references/jvm.md), [dotnet](references/dotnet.md), [ruby](references/ruby.md), [php](references/php.md). A candidate that stays undecided, or whose owner is unclear: [deep-checks](references/deep-checks.md).

## Request path

1. **Sequential awaits of independent I/O** (medium): the second uses neither the result nor the effect of the first. Safe: one transaction or connection, required order.
2. **Unbounded fan-out** (high) over data-sized input. Safe: a limiter, fixed chunks, a validated maximum, about 10 constants.
3. **Network N+1** (high on lists): an outbound, cache or SDK call per element where a batch, `MGET` or pipeline exists. Database calls: `n-plus-one-scan`.
4. **Blocking I/O on the event loop or async runtime** (high; critical for a network call). Safe: boot, a thread per request.
5. **CPU-heavy work on the request thread** (high) that grows with input. An `async` keyword does not move it off the thread.
6. **Full buffering; payload and serialization cost** (high for uploads): the whole body is held before any byte cap; no compression in app or proxy.
7. **Client, agent or pool built per call** (medium): each call opens a connection. Safe: module scope, a singleton's constructor.
8. **Built per call: regex, validator, template, serializer** (low; medium on a hot path).
9. **Eager or synchronous logging in the hot path** (low): arguments formatted while the level is off.
10. **Lock held across I/O, or one hot global lock** (high).
11. **Super-linear work on request-sized input** (high): a scan, copy or sort inside a loop, both sides growing.

## Overload

12. **Outbound call with no timeout, no total deadline or no propagated deadline** (critical on a request path). Follow the client to its factory and any outer signal. Many libraries default to none; per-phase timeouts are no total.
13. **Inbound server timeouts and limits** (critical when public): keep-alive must outlast the proxy's idle time at every hop, the header timeout must exceed it, bodies need a limit.
14. **No admission control, load shedding or bulkhead** (high when a queue on the path has no bound). Absent everywhere: hardening, unless anyone can trigger §5 or §6.
15. **Health probe that checks a shared dependency** (high): liveness reaches the database or cache, so one blip restarts every pod. Safe: readiness only.

## Second replica

16. **Session or auth state in one process** (high): memory or file sessions, a signing key made at boot, reliance on stickiness.
17. **Process-local state used as truth** (high): a Map, embedded SQLite, id counter or "instance 0" that others must agree with. Safe: fixed reference data.
18. **Limiter, quota, dedupe set or lock held per replica** (high): the real limit is limit × replicas, hand-rolled classes included. A lease guarding correctness needs a fencing token checked at the write.
19. **Local filesystem for uploads or generated files** (high): written here, read by a later request. Safe: scratch used within the request.
20. **Once-per-fleet work run per replica** (critical with side effects): a schedule or migration in every process. Safe: a lock taken before the FIRST effect; an effect ahead of the lock is a finding.
21. **Broadcast that reaches one replica** (high): sockets, SSE or subscriptions with no shared adapter.
22. **Durable work held in process memory** (critical for money and messages): not awaited, `setTimeout` retries, in-process tasks. Safe: a queue, an outbox, or loss accepted in writing.

## Queues

23. **Worker concurrency, prefetch, partitions and the autoscaling signal** (medium): workers < arrival rate × service time, unlimited prefetch, consumers above partitions, CPU scaling on waiting work. Rate unknown: Unconfirmed.
24. **Redelivered jobs** (critical with side effects): no atomic reserve, a lock or visibility shorter than the work, no backoff, no dead-letter queue. `messaging-scan` (distributed-systems) grades it when installed.

## Prove and refute

The test per section, its fix and what else to measure: [fixes](references/fixes.md); each test must fail before the fix. Time only ranks a finding; it never decides that one exists. Never run a kill, fault or two-replica test against production. Read [`precedents/performance.md`](../../../../snippets/precedents/performance.md) by number only when one decides the row.
Up one severity: public entry, or N the user controls. Down one: a proven cache in front, a validated cap.
Do not propose sticky sessions, more replicas, a bigger pool, or a cache over a per-item call: remove the cause.

## Output

```
- <SEVERITY> <path:line>: §<n> <what is wrong> → <what it causes, with N or replicas cited> → <fix> [measured | ESTIMATED | cost not measured]
Unconfirmed: same line + the setting to read or probe to run
Coverage: §1 found 2 · §2 looked, none · … · §24 N/A (no queue)
```

Name all 24 sections. A finding owned by another pack is still printed, with `owner: <pack>` after the path. `NOT-RUN` groups you did not read by hand are `blocked`, never "none".
