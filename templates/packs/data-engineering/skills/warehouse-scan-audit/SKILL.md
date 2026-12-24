---
name: warehouse-scan-audit
description: "Use when asked why the warehouse bill or a model's run is so big (BigQuery, Snowflake, Databricks, Redshift). Finds full scans, unbounded merges, needless rebuilds. Not for budgets (finops) or app queries (database pack)."
kind: skill
pack: data-engineering
allowed-tools: [Read, Grep, Glob, Bash]
---

# warehouse-scan-audit

Ask of each scheduled query: how much does it read, and how much of that does it need? The part that reads files always runs and is free.

## Run it

`bash <this skill's folder>/scripts/warehouse-scan-audit.sh <root>`. Each `== §…` line opens a group of places to read, not findings. Nothing under it: searched and empty. `NOT-RUN`: not searched. It needs the `incremental-load-scan` folder beside it (shared script and dbt reader). `RUN=<folder outside the repository>` keeps the tables, `DIRS="a b"` narrows the search.

**About 40 files or fewer, or no shell:** read every file whole, put each class to it, mark it `checked (manual)`. Pair **every** large table with each model that reads it: the partition column, then the filter on it.

## Classes

(`CO-n` = §n.)

**§1 The partition filter does not work** (medium). The partition column is wrapped in a function, compared with another type, or not filtered; a big table has no `require_partition_filter`. Some engines see through some functions: trust the dry run, not a guess. Safe: small tables. → a plain range on the column, and the required filter. V568

**§2 The merge reads the whole target** (medium). A big partitioned target with no `incremental_predicates`, or a hand-written `MERGE` with no range on the target in `ON`. → bound the target, or replace partitions. V568

**§3 Rebuilt every time** (medium). A table of events or ledger lines rebuilt in full each run; `--full-refresh` in the schedule; a job every five minutes for a report read once a day. Safe: a written weekly compaction. → incremental; a schedule that matches the need. V568

**§4 The same work many times** (low). Three or more views in a chain with several readers; `select *` on a wide column store where a few columns are used. → store the middle step; name the columns. V568

**§5 What really costs most.** Only from a history file the user gives (`HISTORY=<csv, absolute path>`), or live history on their word. It orders the rows above. A costly job with no cause found is reported as `measured, cause not found`, never with a made-up one.

## Prove it

Compare dry-run bytes before and after (V568): `bq query --use_legacy_sql=false --dry_run`, or `EXPLAIN` elsewhere. It uses the user's account, so ask first. Without it write `estimated: not measured`. Recipes: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Data engineering. Only on a scratch target (duckdb, a throwaway container) or one the user names, never on shared or production data. What clears a hit: [`precedents/data-engineering.md`](../../../../snippets/precedents/data-engineering.md).

**Ask how they pay** when it is not known: per byte rewards smaller scans, fixed capacity rewards less time. Report bytes; money goes to the finops pack. The key of a merge is `incremental-load-scan` §2.

## Report

One line per place, opening with its full `path:line`: class, the row or run that goes wrong, who reads the result, the fix, the proof. `[report-with-fix]` when the code shows both ends or a proof ran, `[report-flagged]` when not. Then one coverage line for **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)` or `blocked (<why>)`. A high row is refuted by someone who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)), or marked `self-verified`.
