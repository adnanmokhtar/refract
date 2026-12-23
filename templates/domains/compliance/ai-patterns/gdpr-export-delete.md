---
name: gdpr-export-delete
description: "Pattern: export and erase one person's data (GDPR access and erasure), complete by test and provable later"
kind: ai-pattern
---

# Pattern: export and erase a person's data

**Use it** when the system holds data about people who can ask for it or ask you to delete it. **Not** for data that truly cannot be tied to a person. An id in place of a name is still personal data. When you hold it for a customer business, that business decides and you act on its request: keep the same machinery, change who may start it.

```ts
// Each module owns its tables. The test below fails when a table has no owner.
interface PersonalDataOwner {
  tables: string[];
  export(p: Person): AsyncIterable<{ table: string; row: unknown }>;
  erase(tx: Tx, p: Person): Promise<{ deleted: number; cleared: number; kept?: { rows: number; why: string; until: Date } }>;
}

// Request: a fresh sign-in, then one durable row. Copy the vendor ids now; after the erasure they are gone.
await db.transaction(async (tx) => {
  const run = await erasures.insert(tx, { personId, tenantId, vendorIds: await vendorIdsOf(tx, personId), dueAt: addDays(now, 30) });
  await accounts.close(tx, personId);                    // sessions, tokens and marketing stop here
  await outbox.insert(tx, { topic: "erasure", runId: run.id });
});

// Worker: a finished step is skipped, a failed one is tried again and raises an alert before dueAt.
for (const o of owners) await run.step(`own:${o.tables[0]}`, () => db.transaction((tx) => o.erase(tx, person)));
for (const v of vendors) await run.step(`vendor:${v.name}`, () => v.erase(run.vendorIds[v.name]));   // 404 is done
await run.finish();                                      // keeps id, dates, counts, what was kept; drops vendorIds

it("every personal column in the real schema has an owner", async () => {
  const found = await personalColumns(db);               // from the database, not from the list we wrote
  expect(found.filter((c) => !inventory.has(c))).toEqual([]);
  expect(inventory.tables.filter((t) => !owners.some((o) => o.tables.includes(t)))).toEqual([]);
});
```

`personalColumns` matches names (`email`, `phone`, `address`, `birth`, `ip`, `national`) and all free text. Someone marks each hit personal or not.

Test the erasure by content: fill every table for one person, run it, then search the whole database, files and index for their email, phone and name.

## Export

- Stream it in the background to a private file, in a stable format (JSON), with purposes and recipients beside the data.
- Send a link that needs a sign-in and ends soon (`THR-TOKEN-TTL`). An open link valid for a week is the whole person in one URL. Delete the file after.
- Leave out other people's data: the other side of a chat, a staff member's private note.

## The choices

- **Delete, clear or keep.** Delete when nothing needs the row. Clear the fields when the row counts for books. Keep a field only with a written legal reason and a date, then the same job clears it.
- **Destroying a key.** Where rows cannot change, encrypt per person and destroy the key. GDPR's text does not name this as erasure; have it accepted in writing. It works only if no plain copy and no backup of the key remains.
- **"Do not write to me again."** Keep a keyed hash of the address, or the next import brings the person back.
- **Vendors.** Deleting the contact often leaves events and logs: read what their call removes.
- **Pause.** A few days protect from a stolen session. Show the date and let the person cancel.

## What goes wrong

| Seen | What it does |
|---|---|
| `Promise.allSettled(vendors)`, results unread | the vendor still has the person, and we said it was done |
| the email in the job or the audit row | the erasure keeps what it erased |
| `email = null`, name left in `orders.notes` | found by the next search |
| a restore from last month | everyone erased since then is back |
| cleared rows reported as "shredded" | a false record in front of a regulator |

Rule: `.claude/rules/data-retention.md`.
