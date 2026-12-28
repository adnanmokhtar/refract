---
description: "Fixes the findings of a data audit, or writes the data tests it says are missing, one at a time: a failing proof on a scratch copy, the cause, the whole class. Not for finding faults (/audit-data-quality)."
kind: command
pack: data-engineering
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /data-fix [report-path | finding-id ... | --all] [--write-tests]

**A finding is closed when the check that proved it passes for every variant of its class, on a scratch target, and the detector is quiet.** Rests on [`fix-bug-core.md`](../../../snippets/fix-bug-core.md) and [`proof-oracles.md`](../../../snippets/proof-oracles.md) § Data engineering.

## 1. What to fix

Take the `## What to do next` list of an `/audit-data-quality` report (pasted or a path), the ids given, or one fault whose place, class and evidence the person states (repeat it back). `--write-tests`: each `missing`, `cannot fail` or `never runs` cell of the four-floor table is one finding. **None of these: halt and send them to `/audit-data-quality`.** Never make up a list.

A row another pack owns → its fix command (`/business-fix`, `/ds-fix`, `/backend-fix`, `/db-fix`, `/security-fix`); not installed: fix it here only when the person says so, tagged `owner pack not installed`. A new model → `/add-data-model`.

Order: MUST FIX, SHOULD FIX, OPTIONAL. Inside a tier, the widest cause first: a folder default in `dbt_project.yml`, a macro, an export base class, a CI step, before one model.

## 2. Stop and ask before

- restating history: a backfill, a full refresh, closed periods, a snapshot rebuild (`/backfill-plan`)
- a published shape: a version, a dropped or renamed column, a deprecation date; name the readers
- a migration on the app's database: a trigger, an index, a type (`/add-migration`)
- a policy: retention, masking, erasure, which zone a table serves
- `catchup`, `max_active_runs`, a schedule, a pool, pausing a DAG
- deleting data: copies of personal data, snapshot history, stored files

`askPolicy` decides how ([`ask-policy.md`](../../../snippets/ask-policy.md); its § 6 items are asked under any policy). Park that finding and go on. Never run a load, DAG, backfill, refresh or export on a shared or production target, nor a paid scan without a dry run under the person's limit.

## 3. The loop, one finding at a time

1. **Check it is still true** ([`refute-before-report.md`](../../../snippets/refute-before-report.md)). Refuted: record why, change nothing. Unconfirmed: settle it first.
2. **Make the proof fail** on a scratch target: dbt copied to a temp folder with a duckdb profile and telemetry off (`DO_NOT_TRACK=1`); app code against a throwaway container with the migrations, through the real job; Airflow with its own `AIRFLOW_HOME`. Seed the rows that hurt: a tie, a late row, a change after the window, a delete, a NULL key, an empty batch, a daylight-saving day. It fails on the assertion, not the setup. **No failing proof, no fix.** A new data test is proved the same way: plant the bad row, see it go red, then add it.
3. **Fix the cause** the way a correct sibling does it, at the widest place.
4. **Prove it:** every variant passes; the normal case is unchanged (append-only still appends, the good export still pages); no real row is dropped by a new key. A test at `error` that fails on today's data is a new finding: report it, do not loosen it.
5. **Run the detector again** on the repository. Still reported: the fault moved, reopen it.
6. **Sweep** the class: `N_found == N_fixed + N_explained + N_followup`.
7. Run the project's own suite. One commit per finding (`fix(data): <what drifted> (<id>)`) where the repository's rules allow; otherwise leave it in the worktree and say so. Remove every container you started.

**Not a fix:** `distinct` over duplicates, a wider lookback with no merge, a test turned to `warn`, a `where:` that hides the bad rows, a check that only logs, `try/except` round a failing load, a silent cap, an edited detector.

## 4. Class and cure

Each class of the detectors has its proof in [`proof-oracles.md`](../../../snippets/proof-oracles.md), listed by skill and §. The cures that are easy to get wrong:

| Class | Cure |
|---|---|
| Watermark, load clock (`incremental-load-scan` §1, §3) | `>=` on the source's time, a lookback **and** a merge; save the watermark after the commit |
| Connector landing (§10) | a sink keyed by key and source position |
| New columns, folder defaults (§6) | `append_new_columns` or `fail`, set by folder |
| Overwrite (§7) | dynamic overwrite, `replaceWhere`, or delete and insert in one transaction |
| Window on Airflow 3 (`orchestration-scan` §8) | a named timetable, or read by the injected interval of the schedule you state |
| Overlap, retries (§3, §5) | make the write repeatable first; then limits (ask) |
| Sensors (§6) | `timeout` and `reschedule` |
| Rollups and triggers (`derived-data-scan` §1, §2, §4, §6) | replace a whole period; dirty markers from every column and path; smaller buckets |
| Materialized view (§5) | `CONCURRENTLY` with a plain unique index; a schedule; no `now()` |
| Time buckets (§7 to §10) | two conversions on naive UTC; half-open ranges; zone names |
| Exports (`extract-scan` §1 to §4) | keyset compared in SQL; one snapshot; refuse at the cap; rename when done; text values |
| Personal data (`pii-copy-scan` §1 to §6) | the copy in the erasure job; keyed hash; mask on restore; expiry (policy: ask) |
| Contracts (`contract-diff` §1 to §6) | a version with a date; move readers first |

## 5. Output

```
## /data-fix: 2 closed · 1 uncommitted · 1 escalated · 0 deferred
| Finding | Class | Proof (file or recorded run) | Result | Normal case | State | RE-DETECT |
| DE-IN-1@fct_visits | V542 | tests/visits_tie.sql (duckdb) | fail→green | same | <sha> | quiet |
| DE-PC-2@snap | V565 | recorded run | fail | - | escalated: delete history? | - |
Siblings: 3 found = 2 fixed + 1 explained + 0 follow-up
Re-audit: NO-GO → GO on the touched files
Status: COMPLETE | INCOMPLETE
```

A row with no proof, or whose detector is not quiet, is not closed. Run `/audit-data-quality` again on the touched files. COMPLETE means every MUST FIX is closed or escalated and nothing got worse. End with `## What to do next` ([`review-action-plan.md`](../../../snippets/review-action-plan.md)); then `/learn-from-task`, and for a class seen in two audits, a check in CI.
