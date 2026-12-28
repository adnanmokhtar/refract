---
name: pii-copy-scan
description: "Finds where copies of personal data live and whether deleting a customer really removes them from analytics, snapshots, exports and staging. Not for data in logs or who may read it (security pack)."
kind: skill
pack: data-engineering
allowed-tools: [Read, Grep, Glob, Bash]
---

# pii-copy-scan

The app deletes the customer; the copies stay. For each copy: does it hold a person's data, does the erasure reach it, who can read it, when does it end?

## Run it

`bash <this skill's folder>/scripts/pii-copy-scan.sh <root>` (`RUN=<folder outside the repository>` keeps its tables, `DIRS="a b"` narrows; needs the `incremental-load-scan` folder beside it) prints places to read, never findings: an empty group was searched, `NOT-RUN` was not. About 40 files or fewer, or no shell: read every file whole instead and mark classes `checked (manual)`. By hand: write **every** copy (models, snapshots, rollups, landing tables, stored files, pushes, staging dumps) with its personal columns, beside it the tables the erasure code touches, and compare the two lists line by line.

## Classes

One step lower for an internal copy with access rules. A copy that leaves the organisation keeps its severity. (`PC-n` = §n.)

- **§1 Nobody marked it** (medium): no tag, `meta` or policy, after folder defaults. Would the id do instead of the raw value?
- **§2 Erasure does not reach it** (high): snapshot history, a rollup keyed by email, a stored export, a raw landing table, a view not refreshed, a Delta table with no `VACUUM`. Follow foreign key cascades and delete triggers before you say so. Safe: rotating backups never restored without erasing again.
- **§3 A hash called anonymous** (medium). Plain `sha256` or `md5` of an email or phone is reversed with a list. Safe: a keyed hash (HMAC, key in a secret store) still treated as personal data; a hash used only as an internal join key.
- **§4 Production data in staging** (high): a script, CI job or Makefile restores a dump with no masking step in the same pipeline.
- **§5 Files that never end** (medium). A bucket with no lifecycle rule, a link that does not expire, a dataset with no expiry, a push to a place nobody controls. Safe: an owner sending its own customers to its own sheet; the person's own copy on request.
- **§6 Masking that does not mask** (medium). BigQuery policy tags with no `persist_docs` for columns; a Snowflake tag policy whose type differs from the column's; a Databricks mask on another table than the one people read.

**Never print a person's values: counts only.** A missing retention period or legal basis is `UNDECLARED`, a question for the owner, never your choice. The source tables' own storage and erasure: `schema-integrity-scan` §10.

Proof by class: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Data engineering, on duckdb, a throwaway container or a target the user names, never on shared or production data. What clears a hit: [`precedents/data-engineering.md`](../../../../snippets/precedents/data-engineering.md).

## Report

One line per place, opening with its full `path:line`: class, the row or run that goes wrong, who reads the result, fix, proof; `[report-with-fix]` when the code shows both ends or a proof ran, else `[report-flagged]`. Then **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)` or `blocked (<why>)`. A high row is refuted by someone who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)), or marked `self-verified`.
