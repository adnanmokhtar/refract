---
name: pii-copy-scan
description: "Use when asked where copies of personal data live, or whether deleting a customer really removes them from analytics, snapshots, exports and staging. Not for logs or who may read (security pack)."
kind: skill
pack: data-engineering
allowed-tools: [Read, Grep, Glob, Bash]
---

# pii-copy-scan

The app deletes the customer; the copies stay. For each copy ask: does it hold a person's data, does the erasure reach it, who can read it, and when does it end?

## Run it

`bash <this skill's folder>/scripts/pii-copy-scan.sh <root>`. Each `== §…` line opens a group of places to read, not findings. Nothing under it: searched and empty. `NOT-RUN`: not searched. It needs the `incremental-load-scan` folder beside it (shared script and dbt reader). `RUN=<folder outside the repository>` keeps the tables, `DIRS="a b"` narrows the search.

**About 40 files or fewer, or no shell:** read every file whole, put each class to it, mark it `checked (manual)`. Write down **every** copy (models, snapshots, rollups, landing tables, stored files, pushes, staging dumps) with its personal columns. Beside it write the tables the erasure code touches. Compare the two lists line by line.

## Classes

One step lower for an internal copy with access rules. A copy that leaves the organisation keeps its severity. (`PC-n` = §n.)

**§1 Nobody marked it** (medium). An email, name, phone, address or id number in an analytical table with no tag, `meta` or policy, read after folder defaults. Is the raw value needed, or would the id do? → classify it in YAML, or keep the id only. V566

**§2 Erasure does not reach it** (high). The handler deletes from the source tables, and a copy still has the person: snapshot history, a rollup keyed by email, a stored export, a raw landing table, a view not refreshed, a Delta table with no `VACUUM`. Follow foreign key cascades and delete triggers before you say so. Safe: backups on rotation that are never restored without erasing again. → name the copy in the erasure job, or stop storing the identifier. V565

**§3 A hash called anonymous** (medium). Plain `sha256` or `md5` of an email or phone can be reversed with a list of common values. Safe: a keyed hash (HMAC, key in a secret store) still treated as personal data; a hash used only as an internal join key. → a keyed hash. V567

**§4 Production data in staging** (high). A script, CI job or Makefile restores a production dump into a lower environment with no masking step. Safe: made-up seeds; masking in the same pipeline. → mask on restore. V567

**§5 Files that never end** (medium). Exports in a bucket with no lifecycle rule, a link that does not expire, a raw dataset with no expiry, or a push to a place nobody controls. Safe: a merchant sending its own customers to its own sheet; the person's own copy on request. → an expiry on the file and the link. V565

**§6 Masking that does not mask** (medium). BigQuery policy tags with no `persist_docs` for columns; a Snowflake tag policy whose type differs from the column's; a Databricks mask on another table than the one people read. V566

## Prove it

Erase a made-up person and search every copy for their values (V565). Read as a role with few rights: the values are masked (V566). Hash a list of common emails with the project's function: no match in the shared column (V567). Recipes: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Data engineering. Only on a scratch target (duckdb, a throwaway container) or one the user names, never on shared or production data. What clears a hit: [`precedents/data-engineering.md`](../../../../snippets/precedents/data-engineering.md).

Never print a person's values: counts only. A missing retention period or legal basis is `UNDECLARED`, a question for the owner, never your choice. The source tables' own storage and erasure are `schema-integrity-scan` §10.

## Report

One line per place, opening with its full `path:line`: class, the row or run that goes wrong, who reads the result, the fix, the proof. `[report-with-fix]` when the code shows both ends or a proof ran, `[report-flagged]` when not. Then one coverage line for **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)` or `blocked (<why>)`. A high row is refuted by someone who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)), or marked `self-verified`.
