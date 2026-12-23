# Proof oracles: distributed, locks, leaders, clocks and schedules

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Drive the failure (a duplicate, a kill between two writes, a paused holder, a stepped clock) against the **real broker or store in a container**, at the versions the repo pins. A faked queue or a stubbed client proves nothing. Tier **C** is a container, **T** a tool exit, **S** a static fact with both ends, **L** a live read-only read under `--live`.

- Name the [`../broker-semantics.md`](../broker-semantics.md) row a default rests on. A managed broker's setting that is not in the repo is `UNREAD`.
- Fake timers are fine for client backoff and clock skew, never for Redis TTL, BullMQ locks, SQS visibility or `AckWait`: set those to 1 to 2 s and wait.
- One clean delivery still gives exactly one effect. A fix that turns a duplicate into a loss (`attempts: 1`, at-most-once ack, `removeOnFail: true`) fails, unless a written decision covers it.
- Never the user's brokers or cloud. Any call that may run `kubectl` or `helm` first sets `KUBECONFIG` to an empty scratch file; SQS and SNS run on LocalStack.

Settled questions: [`../precedents/distributed.md`](../precedents/distributed.md).

## Container harness

One harness shape covers most slots: start the broker and the store, put Toxiproxy between the
service and each when a fault needs injecting, drive the failure, count the effects in the store.
The container images and client versions are the ones the repo pins (gate 3).

```ts
// vitest + testcontainers (Node); the same shape exists for Java, Go, .NET and Python
import { GenericContainer, Network } from "testcontainers";
const net = await new Network().start();
const redis = await new GenericContainer("redis:7-alpine").withNetwork(net).withExposedPorts(6379).start();
const pg = await new GenericContainer("postgres:16").withNetwork(net)
  .withEnvironment({ POSTGRES_PASSWORD: "x" }).withExposedPorts(5432).start();
// V292: deliver the same logical message twice, then twice behind a barrier
await handler(msg); await handler(msg);
await Promise.all([handler(msg2), handler(msg2)]);
expect(await countEffects(pg, msg.businessId)).toBe(1);
expect(await countEffects(pg, msg2.businessId)).toBe(1);
```

- **Clocks** (V316–V319): `@sinonjs/fake-timers` / vitest fake timers, `time-machine`, an injected `Clock` or `TimeProvider`, Go `testing/synctest`; the database clock is moved with a session `SET` of a shifted timestamp source or by writing the app clock ahead, never by changing the host clock.

## Class variants

### V310. Release without an owner check: TTL expiry, then release (`coordination-scan` §1)

- **Proof**: The old holder's release after expiry leaves the new holder's lock in place
- `DEL` / `unlink` of a lock key with no check; `GET` → compare in the app → `DEL`, with a pause injected between the read and the delete (`precedents/distributed.md` § 21); a hand-written `DEL` beside a library-managed release
- pass: A's lock expires, B acquires, A releases → B's key survives

### V311. No TTL, or a TTL set non-atomically: holder killed (`coordination-scan` §2)

- `SET k v NX` with no `PX` / `EX`; `setnx` then `expire` in two round trips; Go `SetNX(…, 0)`; Spring `setIfAbsent(k, v)` (2 arguments); redis-py `r.lock(name)` with no `timeout=` (LO3)
- pass: the holder killed → a second acquirer succeeds within the TTL

### V312. Acquire result ignored: pre-held lock (`coordination-scan` §3)

- Redisson `tryLock(…)` as a statement (LO4); `acquire(blocking=False)` unchecked; a redsync `Lock()` error dropped (LO6); `TryAcquire*` null unchecked (LO7); `pg_try_advisory_lock` result discarded
- pass: with the lock pre-held by another holder, the job performs 0 effects

### V313. Lease shorter than the work; renewal missing or unchecked: paused holder (`coordination-scan` §4; fencing → V38)

- redlock `using(…, async (signal) => …)` never reading `signal.aborted` (LO2); `await lock.extend();` with the result dropped and no later check; Redisson `lock(leaseTime)` (watchdog off, LO4); ShedLock `lockAtMostFor` below the job's bound (LO5); redsync `ErrLockAlreadyExpired` dropped (LO6); a fixed-TTL lock around an unbounded loop with no renewal
- pass: the holder paused past the TTL (`SIGSTOP`, a latch, a busy loop: small real TTLs) stops before its next write, or the resource rejects the stale write; for a correctness lock, the fencing token is checked at the write (V38)

### V314. Session advisory lock through a pool or a transaction pooler: pool max 2 (`coordination-scan` §5; pooler config → database `connection-config-scan` §3)

- a session `pg_advisory_lock` through `pool.query`; the same behind `?pgbouncer=true`, port 6432 or `pool_mode = transaction`; a migration wrapper doing the same (LO10)
- pass: with a pool of 2, after "unlock" `pg_locks` shows no orphaned advisory lock, and a second client cannot inherit it

### V315. Leader keeps acting after losing leadership: renewals blocked (`coordination-scan` §6; once-per-fleet → V40)

- client-go `OnStartedLeading` running work under `context.Background()`; `OnStoppedLeading` that only logs; `LeaseDuration > RenewDeadline > 1.2 × RetryPeriod` violated (LO8); a Redis leader key whose holder never re-checks before a side effect
- pass: with A's renewals blocked, A stops acting (or exits) before B starts; on a scratch kind cluster with its own kubeconfig, or client-go's fake clientset

### V316. Wall-clock duration guarding a timeout or lease: wall clock stepped (`coordination-scan` §7)

- `Date.now() - start > limit`; `time.time() - start`; `System.currentTimeMillis() - start`; `DateTime.UtcNow - started`; a Go start time stripped of its monotonic reading (`Round(0)`, `Truncate`, `.UTC()`, a marshalled time: TM1)
- pass: the wall clock stepped back 10 s → the timeout or lease fires on monotonic time (TM2)

### V317. Expiry written on one clock, compared on another: two clocks (`coordination-scan` §8)

- the app writes `expiresAt = now + ttl` and SQL compares `< now()`; a time-ordered id minted on several hosts compared to a floor computed on one host
- pass: app clock = DB clock + 5 s → no early takeover, no overlapping holders, no event skipped past the floor

### V318. Last-write-wins or ordering on wall-clock timestamps: skewed writers (`coordination-scan` §9; client LWW → mobile)

- `incoming.updatedAt > row.updatedAt` from two services; client-supplied `USING TIMESTAMP`; `ORDER BY created_at` across event streams in a projector
- pass: with skewed writers the later write by version wins, and the projection order follows the stream position

### V319. DST and local-time schedules: DST-day fire count (`coordination-scan` §11; CronJob `concurrencyPolicy` → V40)

- a process `TZ` set to a DST zone (`ENV TZ`, a manifest `env: TZ`, a JVM `-Duser.timezone`) with `@Cron` / `cron.schedule` at a time inside the transition hour; an explicit DST `timeZone`; Laravel `->timezone(`; a CronJob without `timeZone` on a cluster whose controller runs in a DST zone (SD6); Laravel timezone schedules (SD3)
- pass: on the DST transition day the job fires the documented number of times (once), under a fake clock in the job's zone
