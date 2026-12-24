---
name: report-generation
description: "Pattern: Report generation (async job, streamed, replica-routed, tenant-scoped)"
kind: ai-pattern
---

# Pattern: Report generation (async job, streamed, replica-routed, tenant-scoped)

**Use it** for exports and reports whose rows grow with use, on demand or scheduled.

**Not** for a small bounded list (answer directly), live counters (metrics), or a warehouse with its own access rules (use those).

## Shape

1. **Request**: check permission, bound the dates, work out allowed columns, insert the job under its unique key, enqueue, answer 202 with the id.
2. **Worker**: check permission again, read at one moment, write row by row to private storage, record the export, mark ready, notify.
3. **Download**: a route that checks the caller may have this job, then signs a short link. Mail the page, not the file link.

The key: `hash(tenant, type, filters, range, columns allowed to this user, row scope of this user, as-of minute)`. Without the last part, tomorrow's request returns today's file.

## Example: the worker

```ts
async function generate(jobId: string) {
  const job = await jobs.claim(jobId);                       // running, with a lease; null: someone has it
  if (!job) return;
  const caller = await access.load(job.userId, job.tenantId);  // as of now, not as of the click
  const spec = SPECS[job.type];
  const cols = spec.columns.filter((c) => !c.needs || caller.can(c.needs));
  if (!caller.can(spec.permission) || hash(cols) !== job.columnsHash) return jobs.fail(jobId, 'access_changed');

  const out = storage.startMultipart(`${job.tenantId}/${jobId}/${job.attempt}.csv`); // private; new per attempt
  let rows = 0;
  try {
    await out.write(BOM + csvLine(cols.map((c) => c.header)));
    await reportDb.tx({ isolation: 'repeatable read', readOnly: true }, async (tx) => {
      const asOf = await tx.now();
      const cursor = tx.stream(spec.query, {                 // database cursor: one snapshot, small memory
        tenantId: job.tenantId, scope: caller.rowScope, filters: job.filters,
        from: job.from, to: job.to,                          // created_at >= from AND created_at < to
      });
      for await (const r of cursor) {
        await out.write(csvLine(cols.map((c) => safeCell(c.render(r, job.format))))); // waits when storage is slow
        rows++;
      }
      await jobs.setAsOf(jobId, asOf);
    });
    const file = await out.complete();                       // nothing visible until here
    await audit.record('report.exported', { job, columns: cols.map((c) => c.key), rows });
    await jobs.ready(jobId, { file, rows });
  } catch (e) {
    await out.abort();
    throw e;                                                 // bounded retry, then "failed" to the user
  }
}

// Text only; a number column stays a number, so -5 is not touched.
const safeCell = (v: Cell) => (typeof v === 'string' && /^[=+\-@\t\r]/.test(v) ? `'${v}` : v);
```

A retry starts a new file. That is simpler than resuming, and right for exports of minutes. For hours, save the key position **together with** the stored part it belongs to; a position saved alone repeats or loses rows. Page queries then need a fixed upper bound, and rows changed meanwhile will differ: say so on the file.

A replica may cancel a long read, and lags. Set its delay for this use, and print the replica's time as "as of".

## Prepared figures

- Refresh on the main database or in the warehouse; a read replica cannot refresh a materialized view. `REFRESH … CONCURRENTLY` needs a unique index.
- Store the refresh time with the data and show it.
- A view does not carry the table's row policies: filter by tenant again.
- Late changes (a refund on last month's order) must reach old buckets: rebuild by changed day, not only today.

## Days

`from` is the start of the first day in the business's zone; `to` is the start of the day **after** the last. Never 23:59:59, never plus 24 hours: some days have 23 or 25. Group by the same zone in SQL.

## Prove it

- Two tenants, two roles, same filters: different files, no hidden column.
- Half a million rows: memory stays level.
- Change rows during the export: totals match the "as of" moment.
- Kill the worker half way: one complete file, never a part.
- An order at 23:30 and one at 00:30 local time: right days.
- The total equals the books for the same period.
