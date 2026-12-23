# Precedents: Data engineering (loads, orchestrators, data tests, rollups, time buckets, exports, copies of personal data)

The verifier opens this for a data-engineering candidate ([`refute-before-report.md`](../refute-before-report.md) § 4). Proofs:
[`proof-oracles.md`](../proof-oracles.md) § Data engineering. A match clears the candidate unless the **Flips** evidence is shown with a `file:line`, a config value or a run.
Numbers are stable. This pack owns the derived copy. A reported number and its business day are business's; live tables and paging database's; consumers and outbox distributed's; an app's scheduler backend's.

## The claim, restated

> Under **[the effective config and where it was read]**, **[the load, retry, backfill, rollup, export or erasure]** running **[file:line]** leaves **[the target]** with
> **[a row doubled, lost, stale, shifted, unmasked, or a test green]** when **[a watermark tie, late row, update, delete, NULL key, 22:30Z row]** arrives.

First: does something scheduled write the copy, and does anyone read it? Read the effective config (model, YAML, `dbt_project.yml`, default) before "it has no key". Two cited ends prove a static fact; replay, ties, DST and paging need a run on a scratch target.

## Loads

- **§ 1** An append-only event table with no `unique_key`. Flips: `updated_at` or a status, or nothing downstream dedupes.
- **§ 2** A strict `>` watermark with a lookback and a merge. Flips: no merge, or a lookback shorter than the source's delay.
- **§ 5** `on_schema_change` unset on a view or table. **§ 6** No `is_incremental()` in one. **§ 7** None in a microbatch model. **§ 8** `insert_overwrite` with no key. **§ 9** `full_refresh: false` on a huge model.
- **§ 15** `distinct` on identical rows. **§ 16** Deletes ignored where the source never deletes. Flips: any erasure or purge touches it. **§ 18** No tombstone when the topic is not compacted and the sink applies deletes.
- **§ 28** Delta `replaceWhere`. **§ 37** Snapshot `check` with no reliable `updated_at`. Flips: `check_cols: all` with audit columns.

## Orchestrators

- **§ 13** `datetime.now()` for a log or name. Flips: it selects rows or names a partition. **§ 14** No `catchup=` on Airflow 3 (off by default). Flips: Airflow 2, or a team that relies on it.
- `all_done` on cleanup and notices is fine; on a publish task it is the fault.

## Data tests

- **§ 3** `warn` on an advisory test. Flips: a key or contract test. **§ 4** A rolling `where:`. Flips: nothing covers the whole table, or the window can be empty.
- **§ 10** `relationships` passes NULLs. Flips: the column is mandatory with no `not_null`. **§ 11** An unenforced key as a hint. Flips: no test covers it. **§ 12** `mostly < 1` on noise. Flips: a key or money.

## Rollups and views

- **§ 17** A counter on a source nobody can change. Flips: any path updates, deletes or truncates. **§ 19** `count + 1` in the source's transaction. Flips: in a job or after commit.
- **§ 20** `count + 1` behind a processed-events key in the same transaction. Flips: committed apart, or no constraint. **§ 21** UTC days beside 15-minute buckets. Flips: a tenant-zone reader sums UTC days.
- **§ 22** A full recompute each pass needs no reconciliation. Flips: its window is shorter than the source still changes. A reconcile that only logs is no control.
- **§ 25** A blocking `REFRESH` off hours. Flips: a request reads the view then. **§ 26** `now()` in a view refreshed often. Flips: a day's window, a weekly refresh.
- **§ 38** A closed-period snapshot. Flips: shown as current. **§ 40** A refresh run outside the repo: ask, never "never refreshed".

## Time buckets

- **§ 27** `AT TIME ZONE 'UTC' AT TIME ZONE tz` on a naive UTC column is right; one conversion is the fault. **§ 29** `BETWEEN` on dates. Flips: timestamps.
- A fixed offset is fine for a zone with no DST, written down.

## Exports

- **§ 30** OFFSET inside one snapshot, or a bound and a unique order. Flips: pages in separate transactions. **§ 39** A limit that refuses out loud, never one that cuts.

## Personal data in copies

- **§ 31** A keyed HMAC still treated as personal. **§ 32** Erased people in rotating backups, erased again on restore. **§ 33** A hash as an internal key. Flips: named `anon_*`, shared.
- **§ 34** A person's own access export, or the owner's own list to its own place. Flips: a destination that is shared or has no access control.

## Cost, lineage, contracts

- **§ 35** No partition filter on a small table. Flips: it grows. **§ 23** `SELECT *` in a staging passthrough. **§ 24** `information_schema`, `{{ this }}`, a CTE name. **§ 36** Registry compatibility: distributed's.
- An unpublished model may change shape.

## Posting

- **§ 41** No consumed copy harmed is Hardening. **§ 42** Print the config value and its source, the version, the zone, the paging key. **§ 43** One setting is one finding.
- **§ 44** A restatement, retention, zone or masking policy is a decision: name it and stop. **§ 45** Never run against production.

## Do not dismiss with

"It has a `unique_key`" (the strategy may be `append`) · "tests pass in CI" (`dbt build` or only `run`?) · "it is reconciled" (does it fail, or log?) · "the DAG is repeat-safe" (run it for last March) · "it is masked" (the snapshot too?).
