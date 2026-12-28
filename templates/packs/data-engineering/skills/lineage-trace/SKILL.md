---
name: lineage-trace
description: "Names who reads a table or column, and what would break if a model were changed or removed; also finds tables named by hand and models nobody reads. Not for whether a given change breaks them (contract-diff)."
kind: skill
pack: data-engineering
allowed-tools: [Read, Grep, Glob, Bash]
---

# lineage-trace

Give the readers you found, and say plainly where you could not look: a table named by hand is invisible to a model graph.

## Run it

`bash <this skill's folder>/scripts/lineage-trace.sh <root>` (`RUN=<folder outside the repository>` keeps its tables, `DIRS="a b"` narrows; needs the `incremental-load-scan` folder beside it) prints places to read, never findings: an empty group was searched, `NOT-RUN` was not. About 40 files or fewer, or no shell: read every file whole instead and mark classes `checked (manual)`. `NODE=model.<name>` traces one table: what feeds it and what reads it, with paths. Search app code, exports, BI files and connector settings for the **physical** name too.

## Classes

(`LN-n` = §n.)

- **§1 A table named by hand** (medium) instead of `ref()` or `source()`. Safe: a CTE, `{{ this }}`, `information_schema`, a macro that resolves it.
- **§2 Layers crossed** (low). A mart or intermediate reads a raw source; a staging model joins two. Safe: a small project whose rule is two layers.
- **§3 A reader nobody declared** (note; medium when it moves money or feeds a partner). An export, app query, dashboard file or reverse sync reads a mart and is not an exposure.
- **§4 Work for nobody** (low). A scheduled model nothing reads, a source nothing uses. Search outside the project first; the owner decides, you name the schedule.

A trace with a place you could not read (a BI tool, another repository, runtime lineage) is headed `PARTIAL`, with the place named. **No readers found is never "safe to remove".**

Proof by class: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Data engineering, on duckdb, a throwaway container or a target the user names, never on shared or production data. What clears a hit: [`precedents/data-engineering.md`](../../../../snippets/precedents/data-engineering.md). For §3 and §4 the two ends are the proof.

## Report

One line per place, opening with its full `path:line`: class, the row or run that goes wrong, who reads the result, fix, proof; `[report-with-fix]` when the code shows both ends or a proof ran, else `[report-flagged]`. Then **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)` or `blocked (<why>)`. A high row is refuted by someone who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)), or marked `self-verified`.
