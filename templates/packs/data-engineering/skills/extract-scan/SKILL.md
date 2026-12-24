---
name: extract-scan
description: "Use when asked whether an export, report file, sheet sync or dump is complete and correct. Finds skipped or doubled rows, tables read at different moments, silent caps, half files and lost digits. Not for file memory."
kind: skill
pack: data-engineering
allowed-tools: [Read, Grep, Glob, Bash]
---

# extract-scan

A file is a copy of the source at one moment. For each export ask: could a row be missed or written twice while it runs, would the reader know if rows were left out, and does each value read back the same?

## Run it

`bash <this skill's folder>/scripts/extract-scan.sh <root>`. Each `== §…` line opens a group of places to read, not findings. Nothing under it: searched and empty. `NOT-RUN`: not searched. It needs the `incremental-load-scan` folder beside it (shared script and dbt reader). `RUN=<folder outside the repository>` keeps the tables, `DIRS="a b"` narrows the search.

**About 40 files or fewer, or no shell:** read every file whole, put each class to it, mark it `checked (manual)`. List **every** export, sync, dump and push, and follow each from the first query to the last status written. The small one beside the good one is where the fault is.

## Classes

One step lower for a one-off admin download. (`EX-n` = §n.)

**§1 Pages over a moving table** (medium; high for money or a partner). The loop moves by page or offset while rows are added or deleted: newest first means every insert pushes a row onto the next page twice. Laravel `chunk` pages by offset. A sort that can tie (`created_at` alone) moves rows between pages. A cursor taken through a JavaScript `Date` loses microseconds. Safe: one `REPEATABLE READ` transaction with a unique sort; a fixed `id <= max`; a key compared in SQL. → page by `(created_at, id)`, `chunkById`, `find_each`. V560

**§2 Tables read at different moments** (medium). Parent and child, or the pages of one table, read in separate statements outside one snapshot: the file has a child with no parent. Safe: `pg_dump`; `mysqldump --single-transaction`; a source that is stopped. → one read-only `REPEATABLE READ` transaction. V561

**§3 Cut without a word, or half a file** (medium). A `slice` or `LIMIT` at a cap with no message. `ready` written before the upload ends. A failed run that leaves its half file where the reader looks. Safe: a cap that refuses with a message. → upload to a temp name, rename, mark ready last; on failure delete and mark failed. V562

**§4 The value changes on the way** (medium). Local time with no zone; money through a float or a locale format; ids, phone and account numbers as numbers, which lose a leading zero or the last digits. Safe: the header names the zone; ISO time with `Z`. → ISO time with offset, decimals and ids as text. V562

## Prove it

Between two pages, insert at the head and delete behind the cursor: the exported ids equal those at the start (V560). Write parents and children during a dump, then restore with foreign keys on (V561). Run above the cap, and break the upload halfway (V562). Read back a row holding a time near midnight, `0.1 + 0.2`, a 17-digit id and a phone that starts with 0 (V562). Recipes: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Data engineering. Only on a scratch target (duckdb, a throwaway container) or one the user names, never on shared or production data. What clears a hit: [`precedents/data-engineering.md`](../../../../snippets/precedents/data-engineering.md).

To another skill: the cost of a deep offset (`query-shape-scan`), formulas in CSV cells (`injection-scan`), memory (`request-path-scan`), who may export (security pack), personal data kept in files (`pii-copy-scan` §5).

## Report

One line per place, opening with its full `path:line`: class, the row or run that goes wrong, who reads the result, the fix, the proof. `[report-with-fix]` when the code shows both ends or a proof ran, `[report-flagged]` when not. Then one coverage line for **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)` or `blocked (<why>)`. A high row is refuted by someone who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)), or marked `self-verified`.
