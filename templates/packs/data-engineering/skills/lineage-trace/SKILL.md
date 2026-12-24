---
name: lineage-trace
description: "Use when asked who reads this table or column, or what breaks if a model is changed or removed. Also finds hidden dependencies and models nobody reads. Not for whether a change breaks them (contract-diff)."
kind: skill
pack: data-engineering
allowed-tools: [Read, Grep, Glob, Bash]
---

# lineage-trace

A model graph is only as good as its references: a table named by hand is invisible to it. Give the readers you found, and say plainly where you could not look.

## Run it

`bash <this skill's folder>/scripts/lineage-trace.sh <root>`. Each `== §…` line opens a group of places to read, not findings. Nothing under it: searched and empty. `NOT-RUN`: not searched. It needs the `incremental-load-scan` folder beside it (shared script and dbt reader). `RUN=<folder outside the repository>` keeps the tables, `DIRS="a b"` narrows the search.

**About 40 files or fewer, or no shell:** read every file whole, put each class to it, mark it `checked (manual)`. To trace one table or model, set `NODE=model.<name>`: it prints what feeds it and what reads it, with paths. Search app code, exports, BI files and connector settings for the physical name too.

## Classes

(`LN-n` = §n.)

**§1 A table named by hand** (medium). `from schema.table` in a model instead of `ref()` or `source()`: the build order and the trace miss it. Safe: a CTE, `{{ this }}`, `information_schema`, a macro that resolves it. → declare the source, use the reference. V559

**§2 Layers crossed** (low). A mart or intermediate model reads a raw source; a staging model joins two. Safe: a small project whose rule is two layers. → a staging model that owns the rename and the cast. V559

**§3 A reader nobody declared** (note; medium when it moves money or feeds a partner). An export, app query, dashboard file or reverse sync reads a mart and is not an exposure, so a breaking change would not list it. → an exposure with an owner.

**§4 Work for nobody** (low). A scheduled model that nothing reads; a declared source that nothing uses. Search outside the project first. The owner decides to retire it: name the schedule and ask.

## Prove it

Walk the tables of the compiled SQL and compare with `edges.tsv` (V559). For §3 and §4 both ends are the proof: the reader and the missing exposure, the schedule and the missing reader. Recipes: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Data engineering. Only on a scratch target (duckdb, a throwaway container) or one the user names, never on shared or production data. What clears a hit: [`precedents/data-engineering.md`](../../../../snippets/precedents/data-engineering.md).

A trace with a place you could not read (a BI tool, another repository, runtime lineage) is headed `PARTIAL`, with the place named. No readers found is never "safe to remove".

## Report

One line per place, opening with its full `path:line`: class, the row or run that goes wrong, who reads the result, the fix, the proof. `[report-with-fix]` when the code shows both ends or a proof ran, `[report-flagged]` when not. Then one coverage line for **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)` or `blocked (<why>)`. A high row is refuted by someone who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)), or marked `self-verified`.
