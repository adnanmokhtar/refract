---
name: extract-scan
description: "Checks whether an export, report file, sheet sync, partner file or database dump is complete and correct: rows skipped or doubled, tables read at different moments, silent caps, half files, lost digits. Not for the memory a file takes."
kind: skill
pack: data-engineering
allowed-tools: [Read, Grep, Glob, Bash]
---

# extract-scan

For each export: could a row be missed or written twice while it runs, would the reader know rows were left out, and does each value read back the same?

## Run it

`bash <this skill's folder>/scripts/extract-scan.sh <root>` (`RUN=<folder outside the repository>` keeps its tables, `DIRS="a b"` narrows; needs the `incremental-load-scan` folder beside it) prints places to read, never findings: an empty group was searched, `NOT-RUN` was not. About 40 files or fewer, or no shell: read every file whole instead and mark classes `checked (manual)`. By hand: follow **every** export, sync, dump and push from its first query to the last status written. The small one beside the good one is where the fault is.

## Classes

One step lower for a one-off admin download. (`EX-n` = §n.)

- **§1 Pages over a moving table** (medium; high for money or a partner). Newest first: every insert pushes a row onto the next page twice. Laravel `chunk` pages by offset. A sort that ties (`created_at` alone) moves rows between pages. **A cursor taken through a JavaScript `Date` loses microseconds.** Safe: one `REPEATABLE READ` transaction with a unique sort; a fixed `id <= max`; a key compared in SQL.
- **§2 Tables read at different moments** (medium): a child with no parent. Safe: `pg_dump`; `mysqldump --single-transaction`; a stopped source.
- **§3 Cut without a word, or half a file** (medium). A cap with no message; `ready` written before the upload ends; a failed run's half file left where the reader looks. Safe: a cap that refuses. Fix: a temp name, rename, mark ready last.
- **§4 The value changes on the way** (medium). Times with no zone; money through a float or a locale format; ids, phones and account numbers as numbers. Safe: the header names the zone.

Proof by class: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Data engineering, on duckdb, a throwaway container or a target the user names, never on shared or production data. What clears a hit: [`precedents/data-engineering.md`](../../../../snippets/precedents/data-engineering.md).

To another skill: the cost of a deep offset (`query-shape-scan`), formulas in CSV cells (`injection-scan`), memory (`request-path-scan`), who may export (security pack), personal data kept in files (`pii-copy-scan` §5).

## Report

One line per place, opening with its full `path:line`: class, the row or run that goes wrong, who reads the result, fix, proof; `[report-with-fix]` when the code shows both ends or a proof ran, else `[report-flagged]`. Then **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)` or `blocked (<why>)`. A high row is refuted by someone who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)), or marked `self-verified`.
