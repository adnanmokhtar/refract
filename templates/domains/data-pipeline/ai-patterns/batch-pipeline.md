---
name: batch-pipeline
description: "Pattern: batch pipeline with a saved place, repeatable writes, bad rows set aside, and a safe backfill"
kind: ai-pattern
---

# Pattern: batch pipeline

For moving rows from one store to another again and again. A user's file: `ai/patterns/bulk-import.md`.

One run at a time per pipeline and scope (the tenant, or "all"). Each batch, in one transaction: bad rows to quarantine, good rows upserted, the place moved.

```sql
SELECT …, updated_at::text AS changed_at FROM orders
 WHERE (updated_at, id) > ($1::timestamptz, $2)
   AND updated_at < now() - interval '10 minutes'      -- later rows may have older ones still uncommitted
 ORDER BY updated_at, id LIMIT 5000;

INSERT … ON CONFLICT (tenant_id, order_id) DO UPDATE SET …
 WHERE fact_orders.updated_at <= EXCLUDED.updated_at;   -- an older copy never wins
```

- **The time travels as text**: a JavaScript `Date` drops microseconds, and the edge row is read again or skipped.
- **The place** is the last row read, good or bad: from good rows only, a bad last row is read for ever.
- **A share of bad rows above the limit** stops the run: that is a changed source, not bad rows. Set-aside rows need a count, an alert and a way to run again.
- **Totals and events**: delete and write the day in one transaction. Collect the whole day first, since a delete in each batch removes what the last batch wrote.
- **Without `ON CONFLICT`** (most warehouses): load to a side table, keep the newest row per key, then `MERGE`. Two source rows for one key make `MERGE` fail or pick at random.
- **Place and data in two systems**: data first, then the place.
- **Late events** compute their hour again. Say how late is too late, and count those.
- **Deletes**: a change log, a deleted mark, or a regular comparison of ids.
- **Change log.** Start from a snapshot taken at a known position. If the log was cleaned before you read it, take a new snapshot; do not jump ahead. An idle consumer can fill the source's disk.

## Publish and backfill

Load a new version, run the checks (count against normal and source, doubles, nulls, freshness, sum of money), then switch the view or partition. Checks after the switch only tell you what readers already saw.

A backfill is the same code with its own saved place and target. Compare counts and money with the live data, explain the difference, switch, keep the old version until someone agrees. Swapping a partition swaps every tenant in it. Hold the source to a rate it can bear, and decide what live runs do meanwhile.
