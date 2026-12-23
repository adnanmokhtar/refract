---
name: grain-probe
description: "Use when asked whether a table has duplicates, what one row means, or why a join inflates a total. Counts keys on a safe copy: NULL keys, fan-out, overlapping history. Not for whether a test exists (data-test-scan)."
kind: skill
pack: data-engineering
allowed-tools: [Read, Grep, Glob, Bash]
---

# grain-probe

Say what one row is in one sentence, then count. Reading the SQL is a guess; three numbers settle it.

## Run it

`bash <this skill's folder>/scripts/grain-probe.sh <root>`. Each `== §…` line opens a group of places to read, not findings. Nothing under it: searched and empty. `NOT-RUN`: not searched. It needs the `incremental-load-scan` folder beside it (shared script and dbt reader). `RUN=<folder outside the repository>` keeps the tables, `DIRS="a b"` narrows the search.

**About 40 files or fewer, or no shell:** read every file whole, put each class to it, mark it `checked (manual)`. Write the sentence and the key of **every** consumed model, then each join in it: is the right side unique on the join column?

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

It passes only with `duplicate_rows = 0` and `null_keys = 0`. Then find the offenders (`group by <key> having count(*) > 1 limit 20`), read one group whole and name the cause: loaded twice, a join, a finer grain than stated, a real repeat, two current rows. V569

**§2 A join that multiplies** (high). The right side's join column is not its unique key; a history table joined with no date range (`at >= valid_from and at < valid_to`); a join with no condition. Count rows before and after: more is fan-out, fewer is lost rows. Safe: a calendar cross join. → join on the key, or reduce the right side to it first. V569

**§3 Broken history** (high). For each natural key: exactly one current row, no two ranges that overlap (facts double), no gap between ranges (facts vanish). V569

**§4 Glued keys** (low). `a || b` with no separator: `('ab','1')` equals `('a','b1')`. → `generate_surrogate_key`, or a separator that cannot occur. V544

## Prove it

Offline first: `dbt seed` and `dbt build -s +<model>` with a duckdb profile in a scratch folder, `--profiles-dir` set to it and `DO_NOT_TRACK=1`; or the compiled SQL on duckdb. App tables: a throwaway container with the migrations. Recipes: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Data engineering. Only on a scratch target (duckdb, a throwaway container) or one the user names, never on shared or production data. What clears a hit: [`precedents/data-engineering.md`](../../../../snippets/precedents/data-engineering.md).

**Before any warehouse probe:** a dry run, the bytes written down, and the user's word for this target and this limit. Put the limit in the query (`maximum_bytes_billed`, a statement timeout). Above it: name fewer partitions and say so, or `NOT-RUN (bound)`. A clean last week does not clear the table. Some engines count distinct approximately: ask for the exact form. Offending values are never printed from a table whose personal data is not classified: counts only.

## Report

One line per place, opening with its full `path:line`: class, the row or run that goes wrong, who reads the result, the fix, the proof. `[report-with-fix]` when the code shows both ends or a proof ran, `[report-flagged]` when not. Then one coverage line for **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)` or `blocked (<why>)`. A high row is refuted by someone who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)), or marked `self-verified`.
