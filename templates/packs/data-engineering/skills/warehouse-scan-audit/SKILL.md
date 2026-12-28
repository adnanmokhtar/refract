---
name: warehouse-scan-audit
description: "Finds why a warehouse bill or a model's run is so big (BigQuery, Snowflake, Databricks, Redshift): full scans, unbounded merges, needless rebuilds. Not for budgets (finops) or an app's queries (database pack)."
kind: skill
pack: data-engineering
allowed-tools: [Read, Grep, Glob, Bash]
---

# warehouse-scan-audit

For each scheduled query: how much does it read, and how much of that does it need? Reading the files is free and always runs.

## Run it

`bash <this skill's folder>/scripts/warehouse-scan-audit.sh <root>` (`RUN=<folder outside the repository>` keeps its tables, `DIRS="a b"` narrows; needs the `incremental-load-scan` folder beside it) prints places to read, never findings: an empty group was searched, `NOT-RUN` was not. About 40 files or fewer, or no shell: read every file whole instead and mark classes `checked (manual)`. Pair **every** large table with each model that reads it: the partition column, then the filter on it.

## Classes

(`CO-n` = §n.)

- **§1 The partition filter does not work** (medium). The column is wrapped in a function, compared with another type, or not filtered; a big table has no `require_partition_filter`. Some engines see through some functions: trust the dry run. Safe: small tables.
- **§2 The merge reads the whole target** (medium). No `incremental_predicates`, or a hand-written `MERGE` with no range on the target in `ON`.
- **§3 Rebuilt every time** (medium). Events or ledger lines rebuilt in full; `--full-refresh` in the schedule; a job every five minutes for a report read once a day. Safe: a written weekly compaction.
- **§4 The same work many times** (low). Three or more views in a chain with several readers; `select *` on a wide column store.
- **§5 What really costs most.** Only from a history file the user gives (`HISTORY=<csv, absolute path>`), or live history on their word. It orders the rows above. A costly job with no cause found is `measured, cause not found`, never a made-up one.

**Ask how they pay** when it is not known: per byte rewards smaller scans, fixed capacity rewards less time. Report bytes; money goes to the finops pack.

A dry run (`bq query --use_legacy_sql=false --dry_run`, or `EXPLAIN`) uses the user's account: ask first. Without it write `estimated: not measured`. Proof by class: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Data engineering, on duckdb, a throwaway container or a target the user names, never on shared or production data. What clears a hit: [`precedents/data-engineering.md`](../../../../snippets/precedents/data-engineering.md). The key of a merge is `incremental-load-scan` §2.

## Report

One line per place, opening with its full `path:line`: class, the row or run that goes wrong, who reads the result, fix, proof; `[report-with-fix]` when the code shows both ends or a proof ran, else `[report-flagged]`. Then **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)` or `blocked (<why>)`. A high row is refuted by someone who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)), or marked `self-verified`.
