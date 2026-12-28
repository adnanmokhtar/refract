---
name: report-generation
description: "Pattern: Report generation (async job, streamed, replica-routed, tenant-scoped)"
kind: ai-pattern
---

# Pattern: Report generation (async job, streamed, replica-routed, tenant-scoped)

For exports and reports whose rows grow with use, on demand or scheduled. A small bounded list answers directly.

1. **Request**: check permission, bound the dates (a default and a maximum), work out allowed columns, insert the job under its unique key, answer 202 with the id. A cap on exports at once per tenant.
2. **Worker**: claim with a lease; check permission again **as of now** and compare the columns with the job's hash (changed: fail with the reason); write row by row to private storage, a new path for each attempt; record who exported which columns, filters and rows; mark ready.
3. **Download**: a route that checks the caller may have this job, then signs a short link (`THR-TOKEN-TTL`). Mail the page, not the file link. Files are deleted on a schedule.

The key: `hash(tenant, type, filters, range, columns allowed to this user, row scope of this user, as-of minute)`. Without the last part, tomorrow's request returns today's file.

- **One moment**: a `repeatable read`, read-only transaction with a database cursor gives one snapshot and level memory. Wait when storage is slow.
- **Nothing visible until complete**: multipart upload finished at the end, aborted on error.
- **A retry starts a new file**: simpler than resuming, and right for exports of minutes. For hours, save the key position **together with** the stored part it belongs to; alone it repeats or loses rows. Those pages need a fixed upper bound, and rows changed meanwhile will differ: say so on the file.
- **A replica** may cancel a long read, and lags. Set its delay for this use, and print the replica's time as "as of".
- **Cells**: a *text* that matches `/^[=+\-@\t\r]/` gets a leading `'`. A number column stays a number, so -5 is not touched. UTF-8 with a byte-order mark for Excel; long ids and phones as text.

## Prepared figures

- Refresh on the main database or in the warehouse; a read replica cannot refresh a materialized view. `REFRESH … CONCURRENTLY` needs a unique index.
- Store the refresh time with the data and show it.
- A view does not carry the table's row policies: filter by tenant again.
- Late changes (a refund on last month's order) must reach old buckets: rebuild by changed day, not only today.

## Days

`from` is the start of the first day in the business's zone; `to` is the start of the day **after** the last. Never 23:59:59, never plus 24 hours: some days have 23 or 25. Group by the same zone in SQL.

Prove: two roles, same filters, different files; half a million rows with level memory; rows changed during the export; the worker killed half way; orders at 23:30 and 00:30 local time; the total equals the books.
