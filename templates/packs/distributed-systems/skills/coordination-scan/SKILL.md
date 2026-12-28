---
name: coordination-scan
description: "Finds locks, leases, leaders and cron jobs that let two workers run at once: release, expiry, renewal, advisory locks, clocks, daylight saving, several replicas. Not queue consumers (messaging-scan) or one process's schedule (job-lifecycle-scan)."
kind: skill
pack: distributed-systems
allowed-tools: [Read, Grep, Glob, Bash]
---

# coordination-scan

A distributed lock is a lease with an end time: the holder can pause past it, and then two run at once. Read-only: never touch a store that is not a scratch container.

A finding needs a **deployed** process and no other control: the helper itself, a check a few lines below, a unique index or a state guard that makes the second run harmless. A `SET NX` used as a cache fill, a rate limit, a one-time token or a duplicate marker is not a lock.

## Run it

`bash <this skill's folder>/scripts/coordination-scan.sh [root ...]` from the repository root (Node and all config). Python, JVM, Go or .NET code: also `scripts/coordination-stacks.sh`, and read [stacks.md](stacks.md). `F2a` is the subject list, `F2b` the project's own safe release, `F3` the replicas and the time zone. `NOT-RUN`: not looked at.

Without Bash, or on about 40 files or fewer: read the lock helper, every caller of it, every scheduled job and every expiry comparison whole.

**For each lock, answer:** what does it protect, and is a second run harmful (a payment, a message, an insert with no unique key) or only wasteful (a note)? How long can the work take (each outside call's timeout times its attempts, or a loop over every tenant) against which expiry? What renews it, and does a failed renewal stop the work before the next write?

## Classes

- **§1 Release without checking the owner** (high): a bare `DEL` in `finally` deletes the next holder's lock. Get, compare in the app, then delete is the narrow form (low). Safe: one script that compares and deletes, or the library's release.
- **§2 No expiry, or set in a second call** (high). redis-py's `lock()` has none unless you pass `timeout`.
- **§3 The result is ignored** (high): `SET NX` or `pg_try_advisory_lock` as a bare statement, a lost null or `false`.
- **§4 The lease is shorter than the work** (high when a second run is harmful): a fixed expiry around a long loop, an `extend()` whose `false` is dropped, redlock's `using` with the signal never read. Safe: `THR-DS-LEASE` (expiry at least twice the bound, or renewal by a third of it with the result checked), and for a harmful effect a fencing number the write itself checks.
- **§5 An advisory lock on the wrong connection** (high for migrations and single runners): a session lock through a pool is unlocked on another connection and stays; behind a transaction-mode pooler it excludes nobody. Safe: `pg_advisory_xact_lock` in the transaction that does the work, or one held client.
- **§6 A leader that keeps working after it lost** (high when it writes): a `leader = true` flag in memory, a check once and then a long loop, a lost-leadership callback that does nothing.
- **§7 A wall clock used as a stopwatch** (medium; high for a lock or lease): `Date.now() - start > limit` with start taken in this process. Not a finding: a log line, a metric, or the age of a stored date.
- **§8 Written on one clock, compared on another** (high when it guards one holder): the app computes `expires_at`, the database compares with `now()`. Safe: both in SQL, or the store's own expiry.
- **§9 Newest wins by timestamp** (high): two services' clocks decide which write survives, or a projection sorts events of several streams by `created_at`. Safe: a version or a sequence.
- **§10 Time as an id** (medium; high when it is a duplicate key).
- **§11 A scheduled job that runs twice, never, or on the wrong day** (medium; high for billing and payouts): a cron on every replica with no lock or claim; a daily key from the local date on hosts with different zones; a local-time schedule in the hour daylight saving repeats or skips. With no `TZ` set the process is UTC and the zone is not a finding.

**Routed** (report here when that pack is not installed): a queue job that outlives its broker lock `messaging-scan` §6; the relay's lease and cursors `dual-write-scan` §3, §6; a lock or limiter in one process's memory performance `request-path-scan`; one process overlapping its own schedule backend `job-lifecycle-scan`; CronJob manifest fields infrastructure `k8s-wiring-scan`; token expiry security.

## Proof

A recipe per class: search `V310` to `V319` in [`proof-oracles.md`](../../../../snippets/proof-oracles.md). A real Redis or Postgres in a container, small real expiries. Two cited lines, the expiry and the work's bound, or both clocks, are proof for §4 and §8. Otherwise *unconfirmed* with the test named. Library facts: [`broker-semantics.md`](../../../../snippets/broker-semantics.md); known false alarms: [`precedents/distributed.md`](../../../../snippets/precedents/distributed.md).

A longer expiry alone is not a fix, and neither is a comment that says the job is quick.

## Output

One line per finding, then one line per class, all eleven:

```
src/jobs/payout.ts:18 [report-with-fix] high §4: the lock lasts 60 s, the loop calls the bank for every merchant (30 s each); a second replica starts paying at 60 s.
  Fix: check extend() before each payment (src/lock.ts:20) and claim the row. Proof: V313, fails today.
Class coverage: §1 checked (3 hits, 1 finding) · §5 checked (0) · §8 UNREAD (managed database clock) · §9 not run (<why>)
```

`[report-flagged]` instead, when one link is unproven: name it. A high finding is confirmed by a reader who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, a second pass and `self-verified`.
