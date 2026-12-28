---
name: acceptance-criteria
description: 'Pattern: Acceptance Criteria (falsifiability, the coverage grid, non-functional bounds, one criterion per claim)'
kind: ai-pattern
pack: product
---

# Pattern: Acceptance Criteria

> **Hard rule.** Each criterion names the observation that would prove it FAILED. Each number has a unit, a percentile where it varies, a place where it is measured and a load. Each requirement is checked against eight cells: empty, partial, error, boundary, concurrent, permission, migration, reversal; each is stated or ruled out.

Not for a trial whose result is a decision (state the question and the time limit), or a defect whose right behaviour is already written. **Halt** when nobody is named as the actor; when a change to an existing screen does not say what that screen does today; when a criterion rests on a standard nobody can open (`DEFERRED`, never passing).

- **Write what is seen, not an intent.** "Should be able to" → what is seen when they do. "Same as X" → what X does. "Just show the latest" → the rule that picks which one. "The user understands" → something that can be seen, or move it out.
- **"And" joins two claims**, so it passes when half is met: two criteria.
- **A number alone is not a bound**: "in 2 seconds" says nothing about which percentile, measured where, with how many rows.
- **Above the limit.** A list, search, import, export, report or job needs its usual volume, its largest, its time, and what happens above the largest: queue and notify, refuse with a message, or page.
- **Reversal** (undo, cancel, delete, revoke, refund) is the cell most often left empty, and the dearest to add later. **Migration**, records made before this change, is the next. **Concurrent** asks: two people on one record, who wins?
- Scope says what is out, not only what is in. A criterion hidden in a paragraph ("it should also…") gets its own line.
- Each requirement is backed by evidence, labelled an assumption, or required by law, security or groundwork, and names the metric it moves or says that it moves none.

## Example

> Before: "Export should be fast and handle errors properly."
>
> **AC-EXPORT-1** Given 10,000 orders, when the owner exports, then the file is ready in 30 s at p95, measured from the click to the download link, with 5 exports running.
> **AC-EXPORT-2** Given more than 50,000 orders, then the export is queued and an email with the link is sent.
> **AC-EXPORT-3** Given storage is down, then the page says the export failed and offers Retry, and no email is sent.
> **AC-EXPORT-4** Given a viewer without `orders.export`, then the server answers 403 and the button is not shown.

`acceptance-criteria-check` tests the wording and joins each id to a test; `/audit-requirements --spec` refutes its rows. Actions with no opposite: `missing-counterparts` (business pack).
