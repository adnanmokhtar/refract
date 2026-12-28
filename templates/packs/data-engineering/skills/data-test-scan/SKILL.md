---
name: data-test-scan
description: "Finds data tests that cannot fail, never run or are missing, in dbt, Great Expectations, Soda or SQLMesh. For asking whether a wrong, empty or late table would be noticed. Not for application tests."
kind: skill
pack: data-engineering
allowed-tools: [Read, Grep, Glob, Bash]
---

# data-test-scan

For each table a person, export or model reads: what bad row would get through a green run?

## Run it

`bash <this skill's folder>/scripts/data-test-scan.sh <root>` (`RUN=<folder outside the repository>` keeps its tables, `DIRS="a b"` narrows; needs the `incremental-load-scan` folder beside it) prints places to read, never findings: an empty group was searched, `NOT-RUN` was not. About 40 files or fewer, or no shell: read every file whole instead and mark classes `checked (manual)`. By hand: list **every** consumed table, its tests with their effective severity, and the CI or DAG step that runs them; go table by table.

The effective severity, `where`, `enabled` and thresholds come first: a folder default in `dbt_project.yml` can turn every test into a warning. `tests.tsv` prints each value and its source. Declared keys are real only on Postgres; Snowflake, BigQuery and Redshift enforce `not_null` only, Databricks also `check`.

## Classes

One step lower for staging tables. (`DQ-n` = §n.)

- **§1 No test of the grain** (medium). `unique` alone lets many NULLs through; columns tested one by one do not test a composite key.
- **§2 It cannot fail** (medium). `warn` on a key, foreign key or contract column; a `where:` slice that can be empty; `enabled: false`; `error_if` above any real volume; `mostly` under 1 on a key; `catch_exceptions` with only `success` read; Soda checks with no row count. Safe: warnings on advisory drift; a rolling `where:` beside a full-table test.
- **§3 Never executed** (medium). `dbt run` and not `build` or `test`; `--select marts+` skips the sources' tests; `|| true`, `continue-on-error`; a checkpoint only in a notebook. Safe: another job runs them; cite it.
- **§4 Nobody notices a dead feed** (medium). A source with no `freshness`, only `warn_after`, or no `loaded_at_field`; `dbt source freshness` never run. Safe: `freshness: null` on static data.
- **§5 Orphans and new statuses pass** (medium). `relationships` skips NULLs. The `accepted_values` list and each `CASE` must be equal, or a new status falls into `else`. Numbers compared as quoted text (`quote: false` missing).
- **§6 A summary never compared with its detail** (medium). Safe: rebuilt in full each run. In app code: `derived-data-scan` §3.
- **§7 An empty load is a success** (medium; low for optional data). Every column test passes on zero rows.
- **§8 Tests in the wrong place** (low). Only on staging while the numbers are made in marts; window or `CASE` logic in an incremental branch with no unit test.

Proof by class: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Data engineering, on duckdb, a throwaway container or a target the user names, never on shared or production data. What clears a hit: [`precedents/data-engineering.md`](../../../../snippets/precedents/data-engineering.md). Soda Core v4 is not open source: read its YAML, never install it.

## Report

One line per place, opening with its full `path:line`: class, the row or run that goes wrong, who reads the result, fix, proof; `[report-with-fix]` when the code shows both ends or a proof ran, else `[report-flagged]`. Then **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)` or `blocked (<why>)`. A high row is refuted by someone who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)), or marked `self-verified`.
