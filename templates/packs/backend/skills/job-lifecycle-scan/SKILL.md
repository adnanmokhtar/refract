---
name: job-lifecycle-scan
description: "Checks background jobs, queues, workers, cron and schedulers, or why a job ran twice, did not run or failed unseen: work lost, doubled or done on stale data. Read-only. Not for duplicate delivery or retry rules (messaging-scan)."
kind: skill
pack: backend
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: job-lifecycle-scan

Background work breaks on what a request never meets: time passing, a deploy, a process that was down, and its own failure.

## Run

1. **List every schedule entry, processor and producer.** About 40 files or fewer, or no shell: read every file whole. Larger: `bash <this skill's folder>/scripts/job-lifecycle-scan.sh <server and worker roots>` from the repository root (`BASE=<branch>` in front compares payloads across a diff, with `scripts/payload-drift.py`). `JLsched`, `JLproc` and `JLprod` are the list, `JL<class>` lines are hits; a failed lane was not looked at.
2. **Open the list of each stack found**: [node](references/node.md), [python](references/python.md), [go](references/go.md), [jvm-dotnet](references/jvm-dotnet.md), [ruby-php](references/ruby-php.md). Most rows rest on what a library does when an option is absent.
3. **Take the list one entry at a time.** Each schedule: §4, §5, §6, §7. Each processor or task: §1, §2, §3, §7. These faults are mostly something missing, so a quiet search clears nothing.
4. **Read one call down** before you clear or report: the guard, the missing-row branch and the failure record can sit in a base class, a wrapper or the use case.

Report when the job runs in a deployed process, nothing handles it, and you can say what is lost, doubled or stale, and when. A default is evidence: cite the entry, the library with its declared version, and the absent option. One link unread: unconfirmed, with the run that settles it.

## Classes

The V-number is the proof ([`proof-oracles.md`](../../../../snippets/proof-oracles.md)).

**§1 The payload carries a model.** An entity or class instance goes on the queue (pickle, a Quartz data map, an object that loses its types in JSON). The job acts on, or saves back, an old copy. Safe: a snapshot that is meant and never written back. V351. High when it writes back or charges; else medium.

**§2 The record is gone.** Can the row be deleted between enqueue and run? If the job's first load throws, it is retried and ends as a dead letter for work nobody needs; the right end is one quiet finish. Every throwing load is a finding until you see its missing branch. Safe: a not-found branch that logs and returns; a discard rule on the base job. V351. Medium.

**§3 The payload changed.** A field or argument was added, renamed or removed while old jobs can still be queued (delay, retry, schedule, dead letter), or a producer sends less than the consumer needs. In a rolling deploy the old code also reads new payloads. Safe: a default for the new argument, a version field, an enforced drain. V351. High.

**§4 A schedule overlaps itself.** The library starts the next run while the last still goes, and the run can outlast its period (growing data, calls with no deadline). Safe: the no-overlap option; a lock or claim taken first; a running flag set before any `await`; a cheap read-only job. V352. High; blocker on money.

**§5 A missed run is never made up.** What happens to this fire time if no process is up, or the scheduler wakes late? In-process schedulers forget it; some drop a run that is one second late. A finding when the work must happen: billing, settlement, renewals, a period close, a report people reconcile. Safe: the run selects everything due and not yet done; a grace time or misfire policy longer than a restart. Merging late runs ("coalesce") is not a grace time. V352. Medium; high for money and period ends.

**§6 The zone is implied or unsafe.** Find the process zone (`JLF2`: image, manifest, settings; none means UTC), then what the job means: an instant, or a local time (a cut-off, end of day, the 1st). Wrong: a local meaning with no zone; a fire time from 00:00 to 03:59 in a zone with daylight saving, which runs twice or never on the change day. V352. Medium; high for a financial cut-off.

**§7 The failure is lost.** When the job throws, who can see it? Wrong: a background task that raises after the 200; a result ignored but later read; a status row left "running"; a worker with no failure listener; a schedule whose only trace is a log line; a `catch` that ends as success. Safe: a failed-job row, a dead letter, a failed status, a counter an alert reads. V353. Medium; high on money.

## Another skill's class

Duplicate delivery, poison messages, retry rules and lock mechanics are distributed-systems'; enqueue inside an open transaction is database's; a schedule every replica runs is performance's (a separate row beside §4); cluster cron manifests are infrastructure's. One line naming the owner; pack not installed: report it here.

## Output

```
job-lifecycle-scan: <libraries and versions> · process zone <…> · <n> schedules, <n> processors, <n> producers · script | read by hand
<file:line>  <severity>  §<n>  <what happens and when>. Absent: <the guard>. Fix: <in the project's own wrapper>. Proof: <V-number: ran | not run>
Unconfirmed: <file:line>  §<n>  <the open link and the run that settles it>
§1 checked (<entries asked> → <findings>) · … · §7 …     (or N/A <reason> · not run <reason> · unread <n> entries)
```

Print all seven. A test on an eager queue, a mocked scheduler or SQLite proves nothing here. Never hide a row instead of fixing it: a longer interval for a guard, more attempts for a deleted row, a removed failure record, UTC for a local cut-off.
