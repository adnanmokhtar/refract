---
name: side-effect-parity-scan
description: "Use when asked whether a port still does everything V1 did around a write: mails, audit rows, webhooks, scheduled jobs, triggers, views and exports lost, sent twice or fired too early on V2. Reads both trees, writes nothing."
kind: skill
pack: migration
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: side-effect-parity-scan

The effects a port loses are the ones no controller shows: an observer's mail, a trait's audit row, a trigger's counter, a nightly job. V2 passes its tests, and nobody is told.

## Run it

**About 60 files or fewer: read both trees whole.** Larger: `bash <this folder>/scripts/side-effect-parity-scan.sh <v2-root> <v1-root> <migration-dir>` (no `<v1-root>`: solo mode; `LIVE=1` reads an uncommitted V1). Group **N** feeds **§N**. Engine exit 1 is candidates; 2, 3 and 4 are blocked: read `ledger.txt`. `BLOCKED`, `NOT-RUN` and `N/A` mean nobody looked.

**Make the table before you judge**: one row per entity and verb (create, update, delete, restore) with the kinds of effect V1 emits (mail, notify, event, job, webhook, audit, activity, search, cache) and V2's, each hook followed to its body and each queue to its worker. A gap in the table is the finding; a keyword hit is not.

## When it is a finding

All four:
1. **V1 emits it for real**: the observer is registered, the trait is on the model, the listener is listed, the schedule line is not commented out, the trigger's migration ran. A job whose target is gone was dead in V1.
2. V2's row differs for the same entity and verb.
3. **You searched every place V2 could do it** and wrote it down: subscribers and listeners in **any** module, outbox consumers, triggers in V2's migrations, CronJobs and repeat jobs, a gateway or another service, `pair-map.tsv`.
4. No ADR with `changes_baseline` and no pair-map reason.

One V1 trait or observer lost is one finding with N verbs.

## The classes

Ask each of every model, job and migration. A subscriber that handles create is where the missing update hides.

1. **Effect dropped** (MG-SE-1). A V2 hook for each verb V1 covers (`PaymentObserver::updated` mails, `PaymentSubscriber` has `afterCreate` only), tied to the same change, such as one status. For a logging trait every V2 write to a logged column must log (group 1d lists them). HIGH for customers, money or audit; MEDIUM for cache or search. Proof V371: count the effects of each verb on both sides.
2. **Sent twice or too early** (MG-SE-2). While both run, a sync inserts V1's rows into V2: does every V2 subscriber that mails or calls out check for a replicated write? Did V1 wait for the commit (`afterCommit`) where V2 enqueues inside the transaction? HIGH; an internal audit row is a data question. V371 in dual-run mode.
3. **Hidden consumer broken** (MG-HC-1). Whoever reads V1's database or files without the app: a view with a grant to another login, a CSV drop, an SFTP or bucket export, a finance workbook. Same object, grant, column names and header line? HIGH unless its owner signed a dated retirement. V372.
4. **Job or consumer not ported** (MG-JB-1). Each V1 schedule line and queue consumer has a V2 `@Cron`, repeat job or CronJob with the same expression, zone and one-at-a-time rule. The common shape: the method was ported and nothing schedules it. A stricter overlap guard is hardening. HIGH when it moves money or stock or releases a hold; MEDIUM for reports. V373.
5. **Database-side logic lost** (DM-10). V1 columns that change with no code touching them: trigger, generated column, cascade. V2's migrations are what the database has; an entity decorator without one changes nothing. A delete that cascaded in V1 may now fail or leave orphans. HIGH. V371 on insert and delete.

## Owners

Hand over the mechanism, keep the V1 difference; when that pack is absent, the row says nobody reviewed the mechanism. In-transaction calls, publish order, outbox: database `transaction-scan` §1, distributed-systems `dual-write-scan`. A schedule's own overlap, misfire and clock changes: backend `job-lifecycle-scan`. Foreign keys in one codebase: database `schema-integrity-scan` §2. A shadow copy that reaches real systems: `cutover-routing-scan` §3. Lost unique keys and soft delete: `data-cutover-orchestrate`.

## Output

One line per finding, standing alone, opening with its full path:

```
v2/src/payments/payment.subscriber.ts:15  §1 HIGH  payment.updated mail lost: V1 PaymentObserver::updated (v1/app/Observers/PaymentObserver.php:21); searched every subscriber, listener, trigger and CronJob in V2: none. Proof V371, not run.
```

Then all five classes: `checked (k candidates → m)`, `N/A (reason)`, `blocked (reason)`, `Unconfirmed-solo (k)`. Unread: `Live, unreviewed (n rows)`.

## Stops

- A behaviour row is `[report-flagged]` until the effect count (V371) or the consumer and schedule lists (V372, V373) are run; a lost foreign-key action with both ends cited may be `[report-with-fix]`.
- Refute each candidate with `../../../../snippets/refute-before-report.md` and `../../../../snippets/precedents/migration.md`; oracles in `../../../../snippets/proof-oracles.md`. A high row needs a second reader; alone, a second pass, tagged `self-verified`.
- Solo mode never says GO. Only a lost foreign-key action can be a finding from the record; the rest is `Unconfirmed-solo` until a run with `--v1=<path>`. A stale job record makes §4 `blocked`.
- Never write into either tree.
