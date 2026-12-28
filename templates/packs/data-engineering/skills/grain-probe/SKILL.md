---
name: grain-probe
description: "Counts what one row of a table really is: duplicates, NULL keys, joins that inflate a total, overlapping history. For a doubled total or a claim that a key is unique. Not for whether a test exists (data-test-scan)."
kind: skill
pack: data-engineering
allowed-tools: [Read, Grep, Glob, Bash]
---

# grain-probe

Say what one row is in one sentence, then count. Reading the SQL is a guess.

## Run it

`bash <this skill's folder>/scripts/grain-probe.sh <root>` (`RUN=<folder outside the repository>` keeps its tables, `DIRS="a b"` narrows; needs the `incremental-load-scan` folder beside it) prints places to read, never findings: an empty group was searched, `NOT-RUN` was not. About 40 files or fewer, or no shell: read every file whole instead and mark classes `checked (manual)`. By hand: write the sentence and the key of **every** consumed model, then ask of each join in it whether the right side is unique on the join column.

## Classes

(`GR-n` = §n.)

**§1 Grain not stated or not checked** (medium). Probe the whole key at once, never column by column:

```sql
select count(*) as rows_total,
       count(distinct <key>) as keys_distinct,
       count(*) - count(distinct <key>) as duplicate_rows,
       sum(case when <any key column> is null then 1 else 0 end) as null_keys
from <model> [where <the partition you name>]
```

It passes only with `duplicate_rows = 0` and `null_keys = 0`. Else read one offending group whole and name the cause: loaded twice, a join, a finer grain than stated, a real repeat, two current rows.

**§2 A join that multiplies** (high). A history table joined with no date range (`at >= valid_from and at < valid_to`) is the one missed. Count rows before and after: more is fan-out, fewer is lost rows. Safe: a calendar cross join.

**§3 Broken history** (high). For each natural key: exactly one current row, no overlap (facts double), no gap (facts vanish).

**§4 Glued keys** (low). `a || b` with no separator: `('ab','1')` equals `('a','b1')`.

## Where the counts run

Offline first: `dbt seed` and `dbt build -s +<model>` with a duckdb profile in a scratch folder (`--profiles-dir`, `DO_NOT_TRACK=1`), or the compiled SQL on duckdb. Proof by class: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Data engineering, on duckdb, a throwaway container or a target the user names, never on shared or production data. What clears a hit: [`precedents/data-engineering.md`](../../../../snippets/precedents/data-engineering.md).

**Before any warehouse probe:** a dry run, the bytes written down, and the user's word for this target and this limit. Put the limit in the query (`maximum_bytes_billed`, a statement timeout). Above it: fewer partitions, said so, or `NOT-RUN (bound)`; a clean last week does not clear the table. Some engines count distinct approximately: ask for the exact form. Values from a table whose personal data is not classified are never printed: counts only.

## Report

One line per place, opening with its full `path:line`: class, the row or run that goes wrong, who reads the result, fix, proof; `[report-with-fix]` when the code shows both ends or a proof ran, else `[report-flagged]`. Then **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)` or `blocked (<why>)`. A high row is refuted by someone who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)), or marked `self-verified`.
