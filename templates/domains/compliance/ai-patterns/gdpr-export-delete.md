---
name: gdpr-export-delete
description: "Pattern: export and erase one person's data (GDPR access and erasure), complete by test and provable later"
kind: ai-pattern
---

# Pattern: export and erase a person's data

When the system holds data about people. An id in place of a name is still personal data. Held for a customer business, that business decides and you act on its request: same machinery, another person starts it.

**Each module owns its tables**: an interface with `tables`, `export(person)` and `erase(tx, person)`, which returns deleted, cleared and kept (rows, why, until). **A test reads the real schema**, not the list you wrote: every column whose name says personal (`email`, `phone`, `address`, `birth`, `ip`, `national`) and all free text must be in the inventory, and every inventory table must have an owner.

**Erasure**: a fresh sign-in, then one durable run row. Copy the vendor ids now; after the erasure they are gone. Close sessions, tokens and marketing in the same transaction. A worker runs a step per owner and per vendor: a finished step is skipped, a failed one tried again and alerted before the due date (a vendor's 404 is done). `Promise.allSettled` with unread results says "done" while the vendor still has the person. The run keeps id, dates, counts and what was kept; it drops the vendor ids.

**Test by content**: fill every table for one person, erase, then search the whole database, files and index for their email, phone and name.

## Facts

- Time to answer: one month under GDPR, 45 days under California's law. Check who asks: an export sent to a stranger is a breach.
- **Export** in the background to a private file, stable format, with purposes and recipients; the link needs a sign-in and ends soon (`THR-TOKEN-TTL`); the file is deleted after. Leave out other people's data: the other side of a chat, a staff member's private note.
- **Delete** when nothing needs the row, **clear** the fields when it counts for books, **keep** a field only with a written legal reason and a date. Tax records run about 5 to 10 years by country.
- **Destroying a key**, where rows cannot change: encrypt per person. GDPR's text does not name this as erasure; have it accepted in writing. It works only if no plain copy and no backup of the key remains.
- **"Do not write to me again"**: keep a keyed hash of the address, or the next import brings the person back.
- **Vendors.** Deleting the contact often leaves events and logs: read what their call removes.
- **Backups** have their own period; after a restore, run the erasures again.
- **A pause** of a few days protects from a stolen session: show the date, let the person cancel.
- The email in the job or the audit row keeps what the erasure erased.
- Production data goes to tests and developers only masked.
