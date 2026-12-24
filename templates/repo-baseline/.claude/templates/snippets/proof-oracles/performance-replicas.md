# Proof oracles: performance, more than one replica

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

A count that does not move between runs proves the defect **exists**; timing only shows what it **costs**. For a cost claim read [`timing.md`](timing.md). Mock a slow downstream at its network edge, never the code under test. Settled questions: [`../precedents/performance.md`](../precedents/performance.md).

## Oracles

- **Two replicas behind round-robin** (V36–V42): A second replica sees the same session, state, limit, file and broadcast, and once-per-fleet work runs once

## Two replicas behind round-robin

**Fails first when:** what holds on one replica breaks on two: a login served by A is unknown to
B, a value written through A is stale through B, the effective limit doubles, an upload 404s on B,
a tick runs twice, an event emitted on B never reaches a client on A, queued work dies with its
process. Run it only in a disposable environment.

```bash
docker compose up -d --scale api=2      # the service under test, reachable only through the proxy below
# proxy: nginx with `upstream app { server api:3000; }`: a name that resolves to several addresses defines one server per
# address, so requests alternate between the replicas; publish the proxy's port, not the replicas'
docker kill -s KILL "$(docker compose ps -q api | head -1)"     # the kill -9 variant
```

- **Prove the alternation first:** ten requests to a route that returns the host name show both replicas. A test that passes because every request hit one replica proves nothing.
- **Override schedules through the path production uses** (`CRON_EXPR`, a feature flag, an env var), never by editing the code under test.
- **Count effects where they land**, rows, outbox entries, a provider mock's call log, not in logs.
- Each class's pass condition is in its variant (V36–V42). A test that passes before the fix proves nothing (§ Failing first, then green).

## Class variants

### V36. Session or auth state in one process: two replicas

- the session store; flash messages and the CSRF token; an OAuth `state` or PKCE verifier held in memory; a WebSocket's auth context
- a per-replica signing secret (generated at boot); a key ring that is not persisted (.NET DataProtection)
- pass: log in through A, then 10 authenticated calls round-robin give 0 × 401; the OAuth round trip completes; both again after `kill -9` of the replica that served the login

### V37. Process-local state used as truth: two replicas

- an eviction that clears only the local copy; read-your-writes; an authorization cache; a per-replica feature flag; a module map keyed by user or tenant
- an embedded SQLite file; an id counter in a module variable; "instance 0" or "primary" work gated on a process index
- pass: write through A, read through B within the TTL, and the value is fresh; ids stay unique across two pods; primary-only work runs exactly once

### V38. Limiter, quota, dedupe set or lock held per replica: two replicas

- an inbound per-IP or per-user limit; a login lockout; an OTP or SMS cap; an outbound third-party quota; a per-tenant plan quota; an in-flight limit
- check-then-insert; a read-modify-write counter; a "send once" flag; a lease with no fencing token; a file lock used as leader election
- pass: a 10/min limit and 30 requests across two replicas accept ≤ 10 (plus the stated tolerance); a provider mock sees ≤ its quota; with the lease holder stopped (`SIGSTOP`) past its TTL, no second write is accepted

### V39. Local filesystem for uploads or generated files: two replicas

- uploads; exports and PDFs served later; thumbnails; temp files shared between requests; local logs used as data; an on-disk queue
- pass: upload through A, then 10 GETs round-robin give 0 × 404; again after the pod is recreated

### V40. Once-per-fleet work run per replica: two or three replicas

- a scheduler decorator; a module-level interval; a scheduler started at boot; an embedded beat; a host crontab; an overlapping Kubernetes CronJob; a DST double-fire; a missed-tick catch-up storm
- a migration in the entrypoint; ORM auto-sync; seeders, index or bucket bootstrap at boot
- pass: the schedule overridden to every 10 s, 5 ticks give exactly 5 executions; `kill -9` of the holder mid-run, and the next tick runs once; 3 simultaneous cold starts on an empty database give 0 crashes and the schema of a single run

### V41. Broadcast that reaches one replica: two replicas

- Socket.IO rooms; a raw WebSocket broadcast; SSE; GraphQL subscriptions; an in-process event emitter feeding clients; presence maps
- pass: a client connected to A receives an event triggered through B within 2 s; presence counts read the same from A and B

### V42. Durable work held in process memory: kill -9

- a `setTimeout` retry; a fire-and-forget email or webhook; an in-memory job array; a framework background task; an in-memory metrics buffer
- pass: enqueue 100, `kill -9` the process after 1 s, restart, and 100 complete: or the loss is an accepted, written decision
