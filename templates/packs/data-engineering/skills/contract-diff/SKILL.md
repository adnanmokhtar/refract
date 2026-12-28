---
name: contract-diff
description: "Tells whether a schema change or migration breaks reports, dbt sources, connectors or exports, and compares two versions of a table for values whose meaning changed. Not for API shapes (http-contract-scan) or event schemas (event-contract-scan)."
kind: skill
pack: data-engineering
allowed-tools: [Read, Grep, Glob, Bash]
---

# contract-diff

For each changed or published table: who reads it, would a changed shape stop a build, and did a value change its meaning while its name stayed?

## Run it

`bash <this skill's folder>/scripts/contract-diff.sh <root>` (`RUN=<folder outside the repository>` keeps its tables, `DIRS="a b"` narrows; needs the `incremental-load-scan` folder beside it) prints places to read, never findings: an empty group was searched, `NOT-RUN` was not. About 40 files or fewer, or no shell: read every file whole instead and mark classes `checked (manual)`. Set `BASE=<branch or sha>` to read a diff, `SNAP_A` and `SNAP_B` for two CSV files (absolute paths). By hand: read **each** migration against every reader that names the column, connector include lists, exports and raw SQL in jobs included.

## Classes

(`SC-n` = §n.)

- **§1 No contract that can fail** (medium). A published model (an exposure, `access: public`, another project) with no enforced contract, or one leaning on a key the engine does not check (only Postgres checks all). Contracts do not work on ephemeral or Python models and materialized views; an incremental also needs `on_schema_change` `append_new_columns` or `fail`.
- **§2 A break with no notice** (high). Removed, renamed or narrowed with no new version and no `deprecation_date`. Or CI compares the project with itself: `--state` points at its own output.
- **§3 `select *` past staging** (low). Safe: `select * from final`.
- **§4 The app's migration breaks a reader** (high): a dbt source, a connector's include list, an export or a job still names the column. Is it the same table? Does the connector fail, or silently stop sending it? Fix: add, move every reader, remove in a later release.
- **§5 Same name, new meaning** (high). Only with two snapshots (given, or `snapshots/<table>_<date>.csv`): the mean moves by 10, 100 or an exchange rate with the rows steady; a new status; a jump in NULLs; hours shifted by a whole number; amounts that now end in 00. Compare a related column before you call it. None: `N/A (no data)`.
- **§6 Times mixed on load** (medium). Snowflake `TIMESTAMP` has no zone by default and `TIMESTAMP_TZ` keeps an offset, not a zone; BigQuery `DATETIME` has none; Postgres `::timestamp` drops it at the session's offset.

Proof by class: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Data engineering, on duckdb, a throwaway container or a target the user names, never on shared or production data. What clears a hit: [`precedents/data-engineering.md`](../../../../snippets/precedents/data-engineering.md).

Who reads a table: `lineage-trace`. The app's own old version during a deploy: `migration-safety` §4.

## Report

One line per place, opening with its full `path:line`: class, the row or run that goes wrong, who reads the result, fix, proof; `[report-with-fix]` when the code shows both ends or a proof ran, else `[report-flagged]`. Then **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)` or `blocked (<why>)`. A high row is refuted by someone who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)), or marked `self-verified`.
