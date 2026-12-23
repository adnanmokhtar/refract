---
name: side-effect-parity-scan
description: "Use when asked whether a port still does everything V1 did around a write: mails, audit rows, webhooks, scheduled jobs, triggers, views and exports lost, sent twice or fired too early on V2. Reads both trees, writes nothing."
kind: skill
pack: migration
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: side-effect-parity-scan

The effects a port loses are the ones no controller shows: an observer's mail, a trait's audit row, a trigger's counter, a nightly job. V2 compiles, passes its tests, and nobody is told.

## Run it

`bash <this folder>/scripts/side-effect-parity-scan.sh <v2-root> <v1-root> <migration-dir>` (leave out `<v1-root>` for solo mode; `LIVE=1` reads an uncommitted V1 in place). First the paired rows (effects per table and event, jobs, triggers, views, foreign-key actions), then groups of `file:line`; group **N** feeds class **§N**. Engine exit 1 means candidates; 2, 3 or 4 means blocked: read `ledger.txt` in the run folder. `BLOCKED`, `NOT-RUN` and `N/A` mean nobody looked.

About 60 files or fewer: read both trees whole. No shell, V1: `observe`, `ObservedBy`, `$listen`, `LogsActivity`, `booted`, `Schedule::`, `ShouldQueue`, `CREATE TRIGGER`, `CREATE VIEW`, `GRANT`, `fputcsv`, `cascadeOnDelete`; V2: subscribers, `@OnEvent`, queue adds, `@Cron`, CronJob manifests, migrations.

**Make the table before you judge**: one row per entity and verb (create, update, delete, restore) with the kinds of effect V1 emits (mail, notify, event, job, webhook, audit, activity, search, cache) and V2's, following each hook to its body and each queue to its worker. A gap in the table is the finding; a keyword hit is not.

## When it is a finding

All four:
1. **V1 emits it for real**: the observer is registered, the trait is on the model, the listener is listed, the schedule line is not commented out, the trigger's migration ran. A job whose target is gone was dead in V1.
2. **V2's row differs** for the same entity and verb.
3. **You searched every place V2 could do it**, and wrote it down: subscribers and listeners in **any** module, outbox consumers, triggers in V2's migrations, CronJobs and repeat jobs, a gateway or another service, `pair-map.tsv`.
4. **No record makes it intended**: an ADR with `changes_baseline`, or a pair-map row with a reason.

One V1 trait or observer lost is one finding with N verbs.

## The classes

Ask each of every model, job and migration. A subscriber that handles create is where the missing update hides.

### 1. Effect dropped (MG-SE-1)
Which verbs does each V1 observer, trait and listener cover? Does the V2 subscriber of that entity have a hook for each? For a logging trait: every V2 write to a logged column must log (group 1d lists them). Is the V2 effect tied to the same change, such as one status? HIGH for customers, money or audit; MEDIUM for cache or search. Proof V371: count the effects of each verb on both sides.

```
BAD:   V1 PaymentObserver::updated mails the receipt     V2 PaymentSubscriber has afterCreate only
GOOD:  V2 afterUpdate on the same status change enqueues the receipt
```

### 2. Sent twice or too early (MG-SE-2)
While V1 and V2 both run: does a sync or replication path insert V1's rows into V2, and does every V2 subscriber that mails or calls out check for a replicated write? Did V1 wait for the commit (`afterCommit`) where V2 enqueues inside the transaction? HIGH: a customer gets it twice, or a job acts on a rolled-back row. An internal audit row is a data question. V371 in dual-run mode.

### 3. Hidden consumer broken (MG-HC-1)
Who reads V1's database or files without going through the app: a view with a grant to another login, a CSV drop, an SFTP or bucket export, a finance workbook? Does V2 have the same object, grant, column names and header line? HIGH unless its owner signed a dated retirement. V372.

### 4. Job or consumer not ported (MG-JB-1)
For each V1 schedule line and queue consumer: which V2 `@Cron`, repeat job or CronJob runs it, with the same expression, zone and one-at-a-time rule? A ported method that nothing schedules is the common shape. A stricter overlap guard is hardening. HIGH when it moves money or stock or releases a hold; MEDIUM for reports. V373.

### 5. Database-side logic lost (DM-10)
Which V1 columns change with no code touching them: trigger, generated column, cascade? What do V2's migrations and schema snapshot declare? They are what the database has; an entity decorator without a migration changes nothing. Does a delete that cascaded in V1 now fail, or leave orphans? HIGH. V371 on insert and delete.

## Owners

Hand over the mechanism and keep the V1 difference. In-transaction calls, publish order and the outbox: database `transaction-scan` §1, distributed-systems `dual-write-scan`. A schedule's own overlap, misfire and clock changes: backend `job-lifecycle-scan`. Foreign keys in one codebase: database `schema-integrity-scan` §2. When that pack is absent, say in the row that nobody reviewed the mechanism. A shadow copy that reaches real systems: `cutover-routing-scan` §3. Lost unique keys and soft delete: `data-cutover-orchestrate`.

## Output

One line per finding, standing alone, opening with its full path:

```
v2/src/payments/payment.subscriber.ts:15  §1 HIGH  payment.updated mail lost: V1 PaymentObserver::updated (v1/app/Observers/PaymentObserver.php:21); searched every subscriber, listener, trigger and CronJob in V2: none. Proof V371, not run.
```

Then all five classes: `checked (k candidates → m)`, `N/A (reason)`, `blocked (reason)`, `Unconfirmed-solo (k)`; what you did not read is `Live, unreviewed (n rows)`.

## Stops

- A behaviour row is `[report-flagged]` until the effect count (V371) or the consumer and schedule lists (V372, V373) are run; a lost foreign-key action with both ends cited may be `[report-with-fix]`.
- Refute every candidate with `../../../../snippets/refute-before-report.md` and `../../../../snippets/precedents/migration.md`; oracles in `../../../../snippets/proof-oracles.md`. A high row needs a second reader: alone, run a second pass and tag it `self-verified`.
- Solo mode never says GO. Only a lost foreign-key action can be a finding from the record; the rest is `Unconfirmed-solo`, settled by a re-run with `--v1=<path>`. A stale job record makes §4 `blocked`.
- Never write into either tree.
