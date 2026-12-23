---
name: batch-pipeline
description: "Pattern: batch pipeline with a saved place, repeatable writes, bad rows set aside, and a safe backfill"
kind: ai-pattern
---

# Pattern: batch pipeline

**Use it** to move rows from one store to another again and again: warehouse loads, syncs, consumers of a change log, backfills. **Not** for a one-time fix of a few rows, a user's file (`ai/patterns/bulk-import.md`), or a business process with waits and approvals.

```ts
async function run(p: Pipeline, scope: string) {                       // scope = the tenant, or "all"
  await withLock(`${p.name}:${scope}`, async () => {                    // one run at a time
    let at = (await places.get(p.name, scope)) ?? p.start;              // { changedAt: string, id }
    const until = await source.nowMinus("10 minutes");                  // later rows may still have older ones uncommitted

    for (;;) {
      const rows = await source.query(
        `SELECT ${p.columns}, updated_at::text AS changed_at FROM orders
          WHERE (updated_at, id) > ($1::timestamptz, $2) AND updated_at < $3 AND ($4 = 'all' OR tenant_id::text = $4)
          ORDER BY updated_at, id LIMIT 5000`, [at.changedAt, at.id, until, scope]);
      if (rows.length === 0) break;

      const { good, bad } = split(rows, p.contract);
      if (bad.length > rows.length * p.maxBadShare) throw new SourceChanged(p.name, bad[0].reason);

      const last = rows[rows.length - 1];                               // last row read, good or bad
      await sink.transaction(async (tx) => {
        await tx.upsert("quarantine", bad, ["pipeline", "source_id", "changed_at"]);
        await tx.query(p.upsertSql, [good]);
        at = { changedAt: last.changed_at, id: last.id };
        await places.set(tx, p.name, scope, at);
      });
    }
  });
}
// upsertSql: INSERT ... ON CONFLICT (tenant_id, order_id) DO UPDATE SET ...
//            WHERE fact_orders.updated_at <= EXCLUDED.updated_at      -- an older copy never wins
```

The time travels as text: a JavaScript `Date` drops microseconds, and the edge row is then read again or skipped.

## The choices

- **Row by row, or a whole day.** Update-or-insert for changing records. For totals and events, delete and write the day in one transaction. Collect the whole day first: a delete in each batch removes what the last batch wrote.
- **Without `ON CONFLICT`** (most warehouses): load to a side table, keep the newest row per key, then `MERGE`. Two source rows for one key make `MERGE` fail or pick at random.
- **Place and data in two systems.** Data first, then the place. The repeated batch does no harm.
- **Change log.** Keep its position, and start from a snapshot taken at a known position. If the log was cleaned before you read it, take a new snapshot; do not jump ahead. An idle consumer can fill the source's disk.
- **Set-aside rows** need a reader: count, alert, and a way to run them again after the fix.

## Publish and backfill

Load to a new version, run the checks, then switch the view or partition. Checks after the live table has changed only tell you what readers already saw.

For a backfill: same code, own saved place, own target. Compare counts and money with the live data, explain the difference, switch, and keep the old version until someone agrees. Swapping a partition swaps every tenant in it: a backfill for one tenant writes only that tenant's rows. Hold the source to a rate it can bear, and decide what live runs do meanwhile.

## What goes wrong

| Seen | What it does |
|---|---|
| `INSERT INTO fact SELECT ...` in a retried job | revenue doubles |
| `WHERE updated_at > last` in batches | rows with the same time vanish |
| place saved from the good rows only | a bad last row is read for ever |
| a renamed source column, `row.amount` | empty values for days, job green |
| `if (event.at < windowStart) skip` | the hour is short, nobody told |

Rule: `.claude/rules/data-pipeline-discipline.md`.
