---
name: bulk-import
description: "Pattern: bulk import that checks every row first, writes in repeatable batches, and reports each row"
kind: ai-pattern
---

# Pattern: bulk import

**Use it** for a file of many records that a person or partner gives you. **Not** for a few pasted lines (check and save them in the request, by the same rules), or for moving your own data between stores (`ai/patterns/batch-pipeline.md`).

Three steps, each a job: **read** into a waiting table, **show** the person what will happen, **write** after a yes.

```ts
// Read: stream, limit, check. Nothing real is written yet.
async function readFile(imp: Import, spec: ImportSpec) {
  const rows = parseStream(await files.stream(imp.fileKey), { ...spec.limits, encoding: "detect" });
  const columns = matchByName(await rows.header(), spec.columns);        // unknown and missing names stop here
  for await (const chunk of inChunks(rows, 1_000, { after: imp.readUpTo })) {
    const checked = chunk.map((r) => ({ importId: imp.id, row: r.number, ...spec.check(columns.pick(r)) }));
    await db.transaction(async (tx) => {
      await waiting.upsert(tx, checked, ["import_id", "row"]);           // repeat of a chunk changes nothing
      await imports.setReadUpTo(tx, imp.id, chunk[chunk.length - 1].number);
    });
  }
  await waiting.markDoubles(imp.id, spec.key);                           // the same SKU twice in one file
  await imports.showPlan(imp.id);                                        // new, changed, unchanged, refused
}

// Write: after the person agreed to that plan.
async function writeRows(imp: Import, spec: ImportSpec) {
  if (spec.policy === "all" && (await waiting.countRefused(imp.id)) > 0) return imports.refuse(imp.id);
  const size = spec.policy === "all" ? null : 500;                     // all: one transaction, no limit
  for (;;) {
    const left = await db.transaction(async (tx) => {
      const rows = await waiting.nextGood(tx, imp.id, size);             // state = 'good'; one worker per import
      for (const r of rows) {
        const res = await products.saveFromImport(tx, {                  // the same service the form uses
          tenantId: imp.tenantId, actor: imp.userId, importId: imp.id,
          key: r.data.sku, fields: r.data.given, seenVersion: r.seenVersion,
        });
        if (!res.ok && spec.policy === "all") throw new RefusedRow(r, res.reason);   // takes everything back
        await waiting.setState(tx, r, res.ok ? "written" : "refused", res.reason);   // same transaction as the record
      }
      return rows.length;
    });
    if (left === 0) break;
  }
  await imports.finish(imp.id);                                          // counts come from the waiting table
}

// A cell that goes back into a CSV or XLSX. `readFile` drops this quote again, or a repaired "+2010…" is stored with it.
export const safeCell = (v: string) => (/^[=+\-@\t\r]/.test(v) ? `'${v}` : v);
```

`fields: given` holds only the columns that were in the file. `seenVersion` was noted when the plan was shown; a record changed since then is refused with a reason, not overwritten.

## The choices

- **All or part.** All: for ledgers and price lists that must agree. A very large "all" is written beside and switched. Part: for contacts and products, with a file of refused rows to repair and send again.
- **Row by row or one statement.** The service keeps rules and events true. When speed matters, one `INSERT ... ON CONFLICT (tenant_id, sku)` with the rules applied before; two rows with one key in the same statement make it fail, so remove doubles first.
- **The same file again.** Tell the person it was imported, when, and by whom, and let them choose. Refusing by hash alone blocks the honest case: the data changed since.
- **Undo.** Only for records nobody touched after. Keep the old values with the batch.
- **From a partner each night.** No person to say yes: set limits (at most 5 percent refused, at most 10 percent removed) and stop beyond them.

## What goes wrong

| Seen | What it does |
|---|---|
| `ON CONFLICT (sku)` | another customer's price is changed |
| stream read for the hash, then used again to save | an empty file is stored |
| "reject all" checked while writing | half is in |
| `0123` opened in Excel | the zero is gone; long barcodes become `6.2E+12` |
| `03/04/2026` | March or April, and nobody asked |
| line number counted by line breaks | wrong row named when a cell holds a break |

Rule: `.claude/rules/import-ingest-discipline.md`.
