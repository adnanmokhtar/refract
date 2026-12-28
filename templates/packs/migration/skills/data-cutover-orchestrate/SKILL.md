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

`bash <this folder>/scripts/data-cutover-orchestrate.sh <v2-root> <v1-root> <migration-dir>` (no `<v1-root>`: solo mode; `LIVE=1` reads an uncommitted V1; `RB=<dir>` for runbooks elsewhere). Group **N** and lines `DC<N>…` feed **§N**. `BLOCKED`, `NOT-RUN` and `N/A` mean nobody looked; a blocked schema lane blocks §5 to §8.

Read the shared runner and target library first: a fault there is one finding with N tables. Then compare each table's call with its siblings': the odd one out is the candidate.

## When it is a finding

1. The file runs in the cutover: a runner, runbook, CI job or flag names it (else hardening).
2. V1 has the column, constraint, id, zone or live writer the step breaks: cite it.
3. Nothing else covers it: runner, library, loader defaults, CDC config, runbook.
4. No ADR with `changes_baseline`, and no declared lag with a matching threshold.

## The classes

Ask all twelve of **each table**. HIGH unless said.

1. **Not resumable, repeatable or throttled** (DM-1). An insert with fresh ids where siblings upsert; death between the batch and its checkpoint. Proof V374: kill at half, resume, run twice.
2. **Overwrites newer rows** (DM-2). A live writer (sync, CDC, V2 itself) and an upsert with no `WHERE t.updated_at < EXCLUDED.updated_at` or version. No other writer: refuted. BLOCKER on money. V374.
3. **No reconcile, or one that hides the drift** (DM-3). Money added up, not only counted; options that hide case, trailing spaces or time (`references/loaders-and-reconcilers.md`); a sample with no stated rate. V375: plant one bad row per kind in a scratch copy and see it reported.
4. **Two transforms** (DM-4). The sync spreads the backfill's mapper and overrides a field. V376: one row through both paths.
5. **Ids lost** (DM-5). Ids and document numbers that left the system in links, mails, PDFs, payment providers: V2 resolves the old one, and a printed number is copied, never rebuilt. V377.
6. **Cast or zone drift in the load** (DM-6). The values a cast really meets (a `tinyint` that goes to 3), the loader's session zone against the zone V1 wrote in, zero dates. V375.
7. **Soft delete lost** (DM-7). Deleted V1 rows that show in a V2 list, count, export or raw query. V1 checked uniqueness on live rows only: is V2's unique index partial? MEDIUM for that alone. V378.
8. **Orphans and duplicates** (DM-8). Keys V2 adds that V1 never enforced, counted before the load with a decision; or rows vanish (`uniqBy`, `DO NOTHING` on a natural key, `INSERT … SELECT`). `DO NOTHING` on the row's own V1 id is fine. V379.
9. **Sequence not reset** (DM-9) past the highest id after the last replay. UUID keys: refuted. V380: the first insert.
10. **Flip not gated or not fenced** (DM-11). The read flag requires the checkpoint **and** the reconcile, and something produces both signals. Before the write flip V1's writers are paused and their rights revoked, in the script that really runs. BLOCKER when the flag already reads V2. V381.
11. **No way back** (DM-12). V2's writes reach V1 after the flip; the point of no return is named and signed; the same release does not drop or rename V1's tables. BLOCKER on money. V382.
12. **Mapping changed half way** (DM-13). The checkpoint's mapping version is older than the code's with its cursor past 0, and nothing re-maps the rows done. MEDIUM; HIGH on money or ids. V376.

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
- Refute each candidate with `../../../../snippets/refute-before-report.md` and `../../../../snippets/precedents/migration.md`; oracles in `../../../../snippets/proof-oracles.md`. High and blocker rows need a second reader; alone, a second pass, tagged `self-verified`.
- Solo mode never says CLEAR. §5, §6 and §8 need a fresh recorded row, else `Unconfirmed-solo`.
