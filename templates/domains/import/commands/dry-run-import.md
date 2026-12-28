---
description: "Checks a data file before it is imported (which rows would fail, doubles, what a repeat does), or audits the import code: another customer's data overwritten, half-finished runs, memory. Writes nothing; ends with a verdict."
allowed-tools: [Read, Write, Grep, Glob, Bash]
---

# /dry-run-import [file] [import type or path]

With a file: what would happen to each row. Without one: is the import itself safe. It never writes to a business table, an import record or a queue, and never calls the import address.

1. **Find the import**: upload route, reader, column list, row check, writer, job, report, and the form or service that saves one such record. More than one path to the same table is worth a line.
2. Put `.claude/lenses/import-review.md` to it.
3. **Two lists**: what the form checks, sets and sends for one record, and what the import does. Each difference is a finding or a written decision.
4. **With a file**, on a copy in a temporary folder: find encoding, separator, header, rows and size by reading, not by the name. Run the project's own row check through a small script that only imports that function; if it cannot run without writing, check against the column list and say `CHECKED BY READING`. Count doubles of the key inside the file. Compare with existing records only on a local or test database, by read.
5. **Four runs**: the same file twice; a stop half way and a start again; two people at once; someone edits a record while it runs.

What refutes: a unique index with the tenant in it, a limit in the upload step, a check inside the service. In doubt it stays, as `Unconfirmed`.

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

Another tenant's data first, then lost or doubled rows; a line per finding. A file with refused rows is not a fault of the code: keep the two apart. **!** in the lens is a BLOCKER, and an open one is **NO-GO**, however clean the file. **GO-UNVERIFIED (n)**: only open items. **GO**: neither.
