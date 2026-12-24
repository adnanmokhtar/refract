---
description: "Use when asked to check a data file before importing it, or to audit or review an import: which rows would fail, double records, another customer's data overwritten, half-finished imports, memory. Writes nothing; ends with a verdict."
allowed-tools: [Read, Write, Grep, Glob, Bash]
---

# /dry-run-import [file] [import type or path]

With a file: what would happen to each row. Without one: is the import itself safe. It never writes to a business table, an import record or a queue, and never calls the import address.

## How to run

1. **Find the import**: upload route, reader, column list, row check, writer, job, report. `rg -in "import|csv|xlsx|papaparse|exceljs|fast-csv|openpyxl|read_csv|LOAD DATA|COPY .* FROM"`. More than one path to the same table is worth a line.
2. **Read those files whole, freely, first**, and the form or service that saves one such record. Note everything wrong, of any kind, with `path:line`.
3. Then put every question of `.claude/lenses/import-review.md` to it.
4. **Compare two lists**: what the form checks, sets and sends for one record, and what the import does. Each difference is a finding or a written decision.
5. **With a file**: work on a copy in a temporary folder. Find encoding, separator, header, rows and size by reading, not by the name. Run the project's own row check through a small script that only imports that function. If the check cannot run without writing, say so and check by hand against the column list: `CHECKED BY READING`. Count doubles of the key inside the file. Compare with existing records only on a local or test database, by read.
6. **Play four runs**: the same file twice; a stop half way and a start again; two people at once; someone edits a record while it runs.
7. **Refute**: a unique index with the tenant in it, a limit in the upload step, a check inside the service. Drop a note only when you can quote it. In doubt it stays, as `Unconfirmed`.
8. Print everything that stands, then ask once more: what else is wrong that no question named?

## Report

```
## /dry-run-import: <NO-GO | GO-UNVERIFIED (<n>) | GO>   <type>   nothing was written

File: <rows>, <encoding>, <separator>; columns matched <n>, unknown <names>, missing <names>
Rows: good <n>, refused <n>, double <n>   policy <all | part>: <what that means for this file>
| Row | Column | Reason | Value (personal data masked) |      first 20; the rest in <temporary file>

<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <what goes wrong, for whose data>
  Fix: <in the project's own helper>. Verify: <test>
Unconfirmed: <path:line>  <open link> · <what settles it>

Run again: <what happens>   Stopped half way: <what is left>   Undo: <how, or none>
## What to do next
```

- Another tenant's data first, then lost or doubled rows. Every finding has its own line.
- A file with refused rows is not a fault of the code: keep the two apart.
- An open BLOCKER is **NO-GO**, however clean the file.
