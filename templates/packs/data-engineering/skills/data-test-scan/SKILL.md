---
name: data-test-scan
description: "Use when asked whether data tests would catch a wrong table, or to review dbt, Great Expectations, Soda or SQLMesh checks. Finds tests that cannot fail, never run or are missing. Not for application tests."
kind: skill
pack: data-engineering
allowed-tools: [Read, Grep, Glob, Bash]
---

# data-test-scan

A green test run means nothing until you know the test runs, can fail, and would stop someone. For each table that a person, export or model reads, ask: what bad row would get through?

## Run it

`bash <this skill's folder>/scripts/data-test-scan.sh <root>`. Each `== §…` line opens a group of places to read, not findings. Nothing under it: searched and empty. `NOT-RUN`: not searched. It needs the `incremental-load-scan` folder beside it (shared script and dbt reader). `RUN=<folder outside the repository>` keeps the tables, `DIRS="a b"` narrows the search.

**About 40 files or fewer, or no shell:** read every file whole, put each class to it, mark it `checked (manual)`. List **every** consumed table, then its tests with their effective severity, then the CI or DAG step that runs them. Go table by table.

## Read first

The effective severity, `where`, `enabled` and thresholds, and where each came from: a folder default in `dbt_project.yml` can turn every test into a warning. `tests.tsv` from the dbt reader prints value and source. Declared keys are real only on Postgres; Snowflake, BigQuery and Redshift enforce `not_null` only, Databricks also `check`. Elsewhere uniqueness needs a data test.

## Classes

One step lower for staging tables. (`DQ-n` = §n.)

**§1 No test of the grain** (medium). No enabled, failing test says one row per key. `unique` alone lets many NULLs through. Columns tested one by one do not test a composite key. → `unique` and `not_null`, or `unique_combination_of_columns`. V553

**§2 It cannot fail** (medium). `severity: warn` on a key, foreign key or contract column; `where:` a slice that can be empty; `enabled: false`; `error_if` above any real volume; `mostly` under 1 on a key; `catch_exceptions` with only `success` read; Soda checks with no row count; a check that does not block. Safe: warnings on advisory drift checks; a rolling `where:` beside a full-table test. → `error`. V553

**§3 Never executed** (medium). CI or the schedule runs `dbt run` and not `build` or `test`; `--select marts+` skips the sources' tests; `|| true` or `continue-on-error`; a checkpoint only in a notebook. Safe: another job runs them (cite it). → `dbt build`, with the exit code kept. V554

**§4 Nobody notices a dead feed** (medium). A source with no `freshness`, with only `warn_after`, or with no `loaded_at_field`; `dbt source freshness` never run. Safe: `freshness: null` on static data. → `error_after` and `loaded_at_field`. V555

**§5 Orphans and new statuses pass** (medium). `relationships` on a column that can be NULL and should not be. A `CASE` on values that `accepted_values` does not list the same way: a new status falls into `else`. Numbers compared as quoted text (`quote: false` missing). → `not_null` beside it; the two lists equal. V553

**§6 A summary never compared with its detail** (medium). A daily, summary or aggregate model with no test that its total equals the source's. Safe: rebuilt in full each run. In app code it is `derived-data-scan` §3. V564

**§7 An empty load is a success** (medium; low for optional data). Every column test passes on zero rows. No row-count check on the source or model, no check of affected rows in the loader. → a minimum row count. V556

**§8 Tests in the wrong place** (low). Tests only on staging while the numbers are made in marts; window or `CASE` logic in an incremental branch with no unit test. V553

## Prove it

Plant the bad row in a scratch copy (a duplicate key, a NULL key, an unknown status, an empty batch, an old `loaded_at`) and run the project's own command: it must exit with an error (V553, V555, V556). Break one test on purpose: the CI command fails (V554). dbt runs on duckdb with a profile in a scratch folder and telemetry off (`DO_NOT_TRACK=1`). Recipes: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Data engineering. Only on a scratch target (duckdb, a throwaway container) or one the user names, never on shared or production data. What clears a hit: [`precedents/data-engineering.md`](../../../../snippets/precedents/data-engineering.md).

Soda Core v4 is not open source: read its YAML, never install it.

## Report

One line per place, opening with its full `path:line`: class, the row or run that goes wrong, who reads the result, the fix, the proof. `[report-with-fix]` when the code shows both ends or a proof ran, `[report-flagged]` when not. Then one coverage line for **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)` or `blocked (<why>)`. A high row is refuted by someone who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)), or marked `self-verified`.
