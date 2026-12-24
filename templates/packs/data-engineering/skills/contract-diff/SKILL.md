---
name: contract-diff
description: "Use when asked whether a schema change or migration breaks reports, dbt sources, connectors or exports, or to compare two versions of a table. Not for API shapes (http-contract-scan) or event schemas (event-contract-scan)."
kind: skill
pack: data-engineering
allowed-tools: [Read, Grep, Glob, Bash]
---

# contract-diff

Somebody reads the table you are changing. For each changed or published table ask: who reads it, would a changed shape stop a build, and did a value change its meaning while its name stayed?

## Run it

`bash <this skill's folder>/scripts/contract-diff.sh <root>`. Each `== §…` line opens a group of places to read, not findings. Nothing under it: searched and empty. `NOT-RUN`: not searched. It needs the `incremental-load-scan` folder beside it (shared script and dbt reader). `RUN=<folder outside the repository>` keeps the tables, `DIRS="a b"` narrows the search.

**About 40 files or fewer, or no shell:** read every file whole, put each class to it, mark it `checked (manual)`. Read **each** migration against every reader that names the column: dbt sources, connector lists, exports, raw SQL in jobs. Set `BASE=<branch or sha>` to read a diff, `SNAP_A` and `SNAP_B` for two CSV files (absolute paths).

## Classes

(`SC-n` = §n.)

**§1 No contract that can fail** (medium). A published model (an exposure, `access: public`, another project) with no enforced contract, or one that leans on a key the engine does not check (only Postgres checks all). Contracts do not work on ephemeral or Python models and materialized views; an incremental also needs `on_schema_change` `append_new_columns` or `fail`. → `contract: {enforced: true}` with types, and data tests for uniqueness. V557

**§2 A break with no notice** (high). A column removed, renamed or narrowed in a published model with no new version and no `deprecation_date`. Or CI compares the project with itself: `--state` points at its own output. Safe: a model nobody reads yet. → a new version, the old one kept until a date. V557

**§3 `select *` past staging** (low). A new source column walks into a published table. Safe: `select * from final` at the end of the model; a staging pass-through. V557

**§4 The app's migration breaks a reader** (high). A dropped, renamed or narrowed column that a dbt source, a connector's include list, an export or a job still names. Check it is the same table. Was the reader moved in an earlier release? Does the connector fail, or silently stop sending it? → add, move every reader, then remove in a later release. V558

**§5 Same name, new meaning** (high). Only with two snapshots (`SNAP_A` and `SNAP_B`, or `snapshots/<table>_<date>.csv` in the repository): the mean moves by 10, 100 or an exchange rate with the row count steady (unit); a new status; a jump in NULLs; the hours shifted by a whole number (zone); amounts that now end in 00. Compare with a related column before you call it. No snapshots: `N/A (no data)`. V553

**§6 Times mixed on load** (medium). Snowflake `TIMESTAMP` means no zone by default; `TIMESTAMP_TZ` keeps an offset, not a zone; BigQuery `DATETIME` has no zone; Postgres `::timestamp` drops it at the session's offset. Is the session's zone fixed in the profile? → a type that knows its zone. V552

## Prove it

Remove a contracted column in a scratch branch: the build fails (V557). Apply the migration to a scratch database and run each reader: it fails before the fix and passes after (V558). Run the daylight-saving rows through the real cast (V552). Recipes: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Data engineering. Only on a scratch target (duckdb, a throwaway container) or one the user names, never on shared or production data. What clears a hit: [`precedents/data-engineering.md`](../../../../snippets/precedents/data-engineering.md).

Who reads a table: `lineage-trace`. The app's own old version during a deploy: `migration-safety` §4.

## Report

One line per place, opening with its full `path:line`: class, the row or run that goes wrong, who reads the result, the fix, the proof. `[report-with-fix]` when the code shows both ends or a proof ran, `[report-flagged]` when not. Then one coverage line for **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)` or `blocked (<why>)`. A high row is refuted by someone who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)), or marked `self-verified`.
