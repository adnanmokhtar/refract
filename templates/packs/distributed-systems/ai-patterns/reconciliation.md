---
name: reconciliation
description: "The job that finds where a projection, cache, search index or second store differs from its source, repairs it, and reports how much."
kind: ai-pattern
pack: distributed-systems
---

# Pattern: Reconciliation (anti-entropy repair of derived stores)

> **Hard rule:** every copy of data (projection, cache, search index, second store, replica) has a job that finds where it differs from the source and repairs it, and a number that says how much. Without it the first to notice is a user.

**Use it** wherever a copy is saved. **Not** when the value is computed on each read, or when being wrong costs nothing. A rebuild (`cqrs.md`, `event-sourcing.md`) repairs one projection; this tells you that you must, and repairs stores that have no log.

## Shape

Walk the source's ids in batches from a saved position, compare versions, set the copy to the source's value where they differ, count the differences, save the position; at the end delete what the source no longer has.

- **The source wins,** always. Name it. The repair **sets**, never adds.
- **How to compare,** the cheapest that sees your kind of drift: counts (a lost batch), checksums per range (any row), a field-by-field sample (one wrong column), how far the copy is behind.
- **Leave out rows changed in the last minutes:** they are late, not wrong.
- **Repair on read** helps what people read; the sweep finds the rest. You need both.
- **At a limited rate.** Very many rows differ: rebuild beside the old one, compare, switch.
- **The number:** rows that differ, and age of the oldest. Alert above zero, or above the delay you accept, **and when the job did not run**: with no number you cannot tell working from doing nothing.

## Where it is needed most

- **Two stores written side by side:** the fix is `outbox.md`; until then, this job.
- **Cache:** an invalidation can get lost. Give every entry an expiry as well.
- **Search index:** compare the sets of ids both ways; a changed mapping needs a reindex.
- **Money held by a provider:** compare your records with theirs, each day.
