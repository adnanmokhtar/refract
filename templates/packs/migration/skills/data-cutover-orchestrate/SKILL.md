---
name: data-cutover-orchestrate
description: "Use when asked whether V1's data can move to V2 safely, before a read or write flip: backfills that restart, overwrite or drop rows, checks that hide drift, lost ids, wrong zones, ungated flips and no way back. Gives a readiness verdict per feature."
kind: skill
pack: migration
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: data-cutover-orchestrate

For data that moves from V1's store to a different V2 store. One store that changes shape belongs to database `migration-safety`.

## The order that works

1. One store is the source of truth per feature, written in the plan (`source_of_truth: v1`).
2. Backfill and live copy (dual write or CDC) use **one** mapper.
3. The backfill resumes from a saved cursor, upserts on V1's id with a version guard, and pauses between batches.
4. Before loading: casts and zones declared, ids kept or mapped, orphans and duplicates counted and decided, sequences reset after.
5. Reconcile: counts per range, money sums, exact rows; again after the live copy catches up.
6. Read flip, behind a flag, only when the checkpoint is complete **and** the reconcile is green.
7. Write flip with V1's writers fenced off, V2's writes replayed into V1, and V1's objects dropped only at a named, signed step after the soak.

## Run it

`bash <this folder>/scripts/data-cutover-orchestrate.sh <v2-root> <v1-root> <migration-dir>` (leave out `<v1-root>` for solo mode; `LIVE=1` reads an uncommitted V1; `RB=<dir>` for runbooks elsewhere). Group **N** and lines `DC<N>…` feed class **§N**. `BLOCKED`, `NOT-RUN` and `N/A` mean nobody looked; a blocked schema lane blocks §5 to §8.

No shell: read every script, sync, loader, flag, release plan and runbook on the data path, table by table. Read the shared runner and target library first: a fault there is one finding with N tables. Then compare each table's call with its siblings': the odd one out is the candidate.

## When it is a finding

1. The file runs in the cutover: a runner, runbook, CI job or flag names it (else hardening)..
2. V1 has the column, constraint, id, zone or live writer the step breaks: cite it.
3. Nothing else covers it: the runner, the library, loader defaults, the CDC config, the runbook.
4. No ADR with `changes_baseline`, and no declared lag with a matching threshold.

## The classes

Ask all twelve of **each table**.

### 1. Not resumable, repeatable or throttled (DM-1)
No checkpoint key, an insert with fresh ids where siblings upsert, no pause, a whole-table read? What if it dies between the batch and the checkpoint? HIGH. Proof V374: kill at half, resume, run twice.

### 2. Overwrites newer rows (DM-2)
Who else writes this V2 table during the backfill? With a live writer, does the upsert compare `updated_at` or a version? No other writer: refuted. HIGH; BLOCKER on money. V374.

```
BAD:   ON CONFLICT (legacy_id) DO UPDATE SET amount = EXCLUDED.amount
GOOD:  … DO UPDATE SET … WHERE t.updated_at < EXCLUDED.updated_at
```

### 3. No reconcile, or one that hides the drift (DM-3)
Which check names this table? Does it add up money, or only count? Do its options hide case, trailing spaces or time (`references/loaders-and-reconcilers.md`)? Is a sample's rate stated? HIGH. V375: plant one bad row per kind in a scratch copy and see that it is reported.

### 4. Two transforms (DM-4)
Do the backfill and the sync call the same mapper, or does one spread it and override a field? What does the override lose? HIGH. V376: one row through both paths.

### 5. Ids lost (DM-5)
Where did V1's ids and document numbers leave the system: links, mails, PDFs, payment providers, partners? Does V2 resolve the old one, and is a printed number copied, not rebuilt? HIGH. V377.

### 6. Cast or zone drift in the load (DM-6)
For each cast rule, which V1 columns does it touch and which values do they hold (a `tinyint` that goes to 3)? Is the loader's session zone the zone V1 wrote in? Zero dates? HIGH. V375.

### 7. Soft delete lost (DM-7)
Are deleted V1 rows loaded? Does every V2 list, count, export and raw query leave them out? Did V1 check uniqueness on live rows only, and is V2's unique index partial? HIGH; MEDIUM for the unique check alone. V378.

### 8. Orphans and duplicates (DM-8)
Which foreign keys and unique keys does V2 add that V1 never enforced? Is each counted before the load with a decision, or do rows vanish (`uniqBy`, `DO NOTHING` on a natural key, `INSERT … SELECT`)? `DO NOTHING` on the row's own V1 id is fine. HIGH. V379.

### 9. Sequence not reset (DM-9)
Explicit ids loaded into a counter key, and nothing moves it past the highest id after the last replay? UUID keys: refuted. HIGH. V380: the first insert.

### 10. Flip not gated or not fenced (DM-11)
Does the read flag require the checkpoint **and** the reconcile, and does something produce those signals? Before the write flip, are V1's writers paused and their rights revoked, in the script that really runs? HIGH; BLOCKER when the flag already reads V2. V381.

### 11. No way back (DM-12)
After the write flip, how do V2's writes reach V1? Is the point of no return named and signed? Does the same release drop or rename V1's tables? HIGH; BLOCKER on money. V382.

### 12. Mapping changed half way (DM-13)
Is the checkpoint's mapping version older than the code's while its cursor is past 0? Which field changed, and what re-maps the rows already done? MEDIUM; HIGH on money or ids. V376.

One step higher when V2 already serves the reads; one lower for a table nothing reads yet.

## Verdict and output

Per feature, first line of the report: `BLOCK <feature> (§n …)` by default; `CLEAR-UNVERIFIED` when nothing is found but an oracle has not run, or in solo or live mode; `CLEAR` only with the checkpoint and the reconcile result both cited, the reconciler seen to report a planted fault, and every class's oracle run on a scratch copy. What clears it: `RE-BACKFILL <range>`, `RECONCILE`, `FENCE`, then `CLEAR cutover`.

One line per finding, standing alone, opening with its full path:

```
v2/scripts/backfill/fees.ts:20  §2 BLOCKER  upsert sets the amount with no guard while the CDC sink writes it (v2/deploy/cdc/fees.yaml:5). Money. Proof V374. Fix: WHERE updated_at is older.
```

Then all twelve classes: `checked (k → m)`, `N/A (reason)`, `blocked (reason)`, `→ owner (k)`, `Unconfirmed-solo (k)`; unread tables are `Live, unreviewed (k tables)`. A runbook draft (source of truth, checkpoint, reconcile, gate, way back, point of no return) goes to `cutover-<feature>.md` in the run folder; the caller moves it to `ai/runbooks/`.

Lost events and ordering inside a dual write or CDC: distributed-systems `dual-write-scan`. Mails doubled by the sync, and triggers: `side-effect-parity-scan`. Output equality: `parity-proof-scan`.

## Stops

- Never connect to either store, run a backfill or change a flag. Oracles run on scratch copies and are asked for.
- Refute every candidate with `../../../../snippets/refute-before-report.md` and `../../../../snippets/precedents/migration.md`; oracles in `../../../../snippets/proof-oracles.md`. High and blocker rows need a second reader: alone, run a second pass and tag them `self-verified`.
- Solo mode never says CLEAR. §5, §6 and §8 need a fresh recorded row, else `Unconfirmed-solo`.
