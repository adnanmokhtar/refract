---
name: bulk-import
description: "Pattern: bulk import that checks every row first, writes in repeatable batches, and reports each row"
kind: ai-pattern
---

# Pattern: bulk import

For a file of many records that a person or partner gives you. Moving your own data between stores: `ai/patterns/batch-pipeline.md`.

Three steps, each a job:

1. **Read** the stream into a waiting table: match columns by name (unknown and missing ones stop here), check each row, upsert on (import, row) and save the position in the same transaction. Mark keys that come twice in the file.
2. **Show** the plan: new, changed, unchanged, refused.
3. **Write** after a yes, through the service the form uses, in batches; the row's state (`written`, `refused` and why) moves in the record's own transaction. Policy "all": refuse if any row was refused, then one transaction. Counts come from the waiting table. A newer change by hand (`seenVersion` noted at the plan) is refused with a reason, not overwritten.

## Facts

- **Only the columns that were in the file** are written.
- **All or part.** All: for ledgers and price lists that must agree; a very large one is written beside and switched. Part: for contacts and products, with a file of refused rows to repair and send again.
- **Formula guard**: a cell given back that begins with `=`, `+`, `-`, `@`, tab or return gets a `'` in front, and the reader drops that quote again, or a repaired `+2010…` is stored with it.
- **One `INSERT … ON CONFLICT` for speed** fails when two rows of the statement share a key: remove doubles first.
- **The same file again**: say when and by whom it was imported, and let them choose. Refusing by hash alone blocks the honest case.
- **Undo**: records are marked with the import; only those nobody touched after, with the old values kept.
- **From a partner each night** nobody says yes: set limits (at most 5 percent refused, 10 percent removed) and stop beyond them.
- **Excel**: Arabic files are often Windows-1256. `0123` loses its zero, long barcodes become `6.2E+12`, `03/04/2026` is March or April. A line number counted by line breaks names the wrong row when a cell holds a break.
- **A stream read for the hash and used again to save** stores an empty file.
- **Emails and webhooks per row**: decide it, and tell the person first.
- The file is personal data: it has an end.
