---
name: reconciliation
description: "Pattern: Reconciliation (anti-entropy repair of derived stores)"
kind: ai-pattern
pack: distributed-systems
---

# Pattern: Reconciliation (anti-entropy repair of derived stores)

> **Hard rule:** every copy of data (projection, cache, search index, second store, replica) has a job that finds where it differs from the source and repairs it, and a number that says how much. Without it the first to notice is a user.

**Use it** wherever a copy is saved. **Not** when there is one store, when the value is computed on each read, or when being wrong costs nothing.

`cqrs.md` and `event-sourcing.md` can rebuild one projection. This is how you know that you must, and how you repair stores that have no log.

## Shape

```ts
async function sweep(cursor = await checkpoint.load('orders-index')) {
  for await (const ids of source.idsAfter(cursor, { batch: 500 })) {
    const [truth, copy] = await Promise.all([source.versions(ids), index.versions(ids)]);
    const drifted = ids.filter((id) => truth[id] !== copy[id]);
    metrics.rowsDiverged.inc({ store: 'orders-index' }, drifted.length);
    await index.upsert(await source.load(drifted));     // set to the source's value: safe twice
    await checkpoint.save('orders-index', ids.at(-1));  // a crash goes on from here
  }
  await index.deleteMissingFrom(source);                // rows the source no longer has
  await checkpoint.clear('orders-index');               // the next run starts again
}
```

- **The source wins,** always. Name it.
- **How to compare,** the cheapest that sees your kind of drift: counts (a lost batch), checksums per range (any row), a field-by-field sample (one wrong column), how far the copy is behind.
- **Leave out rows changed in the last minutes:** they are late, not wrong.
- **Repair on read** helps what people read. The sweep finds the rest; you need it too.
- **Small and slow:** only the rows that differ, in batches, at a limited rate. Very many: rebuild beside the old one, compare, switch.
- **The number:** rows that differ, and age of the oldest. Alert above zero, or above the delay you accept. Also alert when the job did not run.

## Where it is needed most

- **Two stores written side by side:** one can fail alone. The fix is `outbox.md`; until then, this job.
- **Cache:** an invalidation can get lost. Give every entry an expiry as well.
- **Search index:** compare the sets of ids both ways; a changed mapping needs a reindex.
- **Money held by a provider:** compare your records with theirs, each day.

## Wrong

A copy with no way to repair it. A sweep with no number: you cannot tell working from doing nothing. A repair that adds instead of sets, or that starts from zero after each crash. Correcting the source from the copy.
