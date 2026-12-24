---
name: coordination-scan
description: "Use when asked to check locks, leases, leader election, cron on several replicas or time comparisons, or why two workers did one job: release, expiry, renewal, advisory locks, clocks, daylight saving."
kind: skill
pack: distributed-systems
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: coordination-scan

A distributed lock is a lease with an end time. The holder can pause past that time, and then two run at once. Find the lock,
leader or clock comparison that lets that happen where it does harm. Read-only: never touch a store that is not a scratch container.

## Run it

`bash <this skill's folder>/scripts/coordination-scan.sh [root ...]` from the repository root (Node and all config). Python, JVM, Go or .NET code: also
`scripts/coordination-stacks.sh`, and read [stacks.md](stacks.md). `F2a` is the subject list, `F2b` the project's own safe release, `F3`
the replicas and the time zone. A `NOT-RUN` line means that class was not looked at.

Without Bash, or on about 40 files or fewer: read the lock helper, every caller of it, every scheduled job and every expiry comparison whole.

## For each lock, answer

1. What does it protect, and is a second run harmful (a payment, a message, an insert with no unique key) or only wasteful (a cache refresh)? A
   wasteful one is a note.
2. Is the result of taking it checked before the work? Is the expiry set in the same command?
3. How long can the work take: each outside call's timeout times its attempts, or a loop over every tenant? Against which expiry?
4. What renews it, and does a failed renewal stop the work before the next write?
5. Can the release remove somebody else's lock?

A `SET NX` used as a cache fill, a rate limit, a one-time token or a duplicate marker is not a lock. A hit is a finding when a deployed process runs
it and no other control exists: the helper itself, a check a few lines below, a unique index or a state guard that makes the second run harmless.

## The classes

**§1 Release without checking the owner** (high; low for the narrow form). A bare `DEL` in `finally` deletes the next holder's lock after the
expiry. Get, compare in the app, then delete is the narrow form of it. Safe: one script that compares and deletes, or the library's own release.

**§2 No expiry, or set in a second call** (high). A holder that crashes blocks the job for ever. redis-py's `lock()` has no expiry unless you pass `timeout`.

**§3 The result is ignored** (high). The work runs whether or not the lock was taken: `SET NX` or `pg_try_advisory_lock` as a bare statement, a
lost null or `false`.

**§4 The lease is shorter than the work** (high when a second run is harmful). A fixed expiry around a long loop, an `extend()` whose `false` is
dropped, redlock's `using` with the signal never read. Safe: `THR-DS-LEASE` (expiry at least twice the bound, or renewal by a third of
it with the result checked), and for a harmful effect a fencing number the write itself checks.

**§5 An advisory lock on the wrong connection** (high for migrations and single runners). A session lock taken through a pool: the unlock lands on another connection, and
the lock stays. Behind a transaction-mode pooler it excludes nobody. Safe: `pg_advisory_xact_lock` in the transaction that does the work, or one held client.

**§6 A leader that keeps working after it lost** (high when it writes). A `leader = true` flag kept in memory, a check once and then a long loop, a lost-leadership
callback that does nothing.

**§7 A wall clock used as a stopwatch** (medium; high for a lock or lease). `Date.now() - start > limit` where start was taken in this process: a clock step makes it fire
early or never. Safe: a monotonic clock. Not a finding: a log line, a metric, or the age of a stored date.

**§8 Written on one clock, compared on another** (high when it guards one holder). The app computes `expires_at`, the database compares with
`now()`, or two hosts compare each other's times. Safe: both in SQL, or the store's own expiry.

**§9 Newest wins by timestamp** (high). Two services' clocks decide which write survives, or a projection sorts events of several
streams by `created_at`. Safe: a version number or a sequence.

**§10 Time as an id** (medium; high when it is a duplicate key). Two calls in one millisecond share it.

**§11 A scheduled job that runs twice, never, or on the wrong day** (medium; high for billing and payouts). A cron on every replica with no lock or claim; a daily key made
from the local date on hosts with different zones; a local-time schedule in the hour that daylight saving repeats or skips. With no `TZ` set the process
is UTC and the zone is not a finding.

## Not graded here

A queue job that outlives its broker lock: `messaging-scan` §6. The relay's lease and cursors: `dual-write-scan` §3, §6. A lock or limiter kept in one
process's memory: performance `request-path-scan`. One process overlapping its own schedule: backend `job-lifecycle-scan`. CronJob manifest
fields: infrastructure `k8s-wiring-scan`. Token expiry: security. List them as routed; when that pack is not installed, report them here.

## Prove it

A real Redis or Postgres in a container and small real expiries. Hold past the expiry while a second holder takes the lock, then release (§1); kill the holder (§2); hold it
first, then call the job: no effects (§3); pause the holder past the expiry (`SIGSTOP`, a latch): it must stop before its next write (§4); two connections in the pool, then
count `pg_locks` (§5); block the renewals (§6); step a fake clock (§7, §8, §11). Recipes: search `V310` to `V319` in
[`proof-oracles.md`](../../../../snippets/proof-oracles.md). Two cited lines, the expiry and the work's bound, or both clocks, are proof for §4 and §8. Otherwise *unconfirmed* with
the test named. Library facts: [`broker-semantics.md`](../../../../snippets/broker-semantics.md); known false alarms: [`precedents/distributed.md`](../../../../snippets/precedents/distributed.md).

A longer expiry alone is not a fix, and neither is a comment that says the job is quick.

## Output

One line per finding, then one line per class, all eleven:

```
src/jobs/payout.ts:18 [report-with-fix] high §4: the lock lasts 60 s, the loop calls the bank for every merchant (30 s each); a second replica starts paying at 60 s.
  Fix: check extend() before each payment (src/lock.ts:20) and claim the row. Proof: V313, fails today.
Class coverage: §1 checked (3 hits, 1 finding) · §5 checked (0) · §8 UNREAD (managed database clock) · §9 not run (<why>)
```

`[report-with-fix]`: the lock, the event and the effect are shown. `[report-flagged]`: one link is unproven, and the line names it. A high finding is
confirmed by a reader who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, take a second pass and mark it `self-verified`.
