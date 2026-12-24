# Workflow review lens: domain `workflow`

> **Who reads this.** `@code-reviewer`, when its brief names `lens: .claude/lenses/workflow-review.md`. It adds to the reader's own review. When the business pack's `lifecycle-scan` (§1-§6) has rows, confirm or refute those rows.

Read the changed files whole and note everything wrong. Find every writer and reader of the status, not only those in the diff, then walk one record through its worst day: twice, two people at once, a crash, an answer that comes late. **!** blocks the merge.

- ! Does this write go round the one function that moves state?
- ! Is the current state checked in the same statement or under a lock, and are the changed rows counted?
- ! What does the second identical event do, now and after the record has moved on?
- ! May this person make this move on this record?
- ! Is a mail, charge or call made before the commit, or lost by a crash after it?
- ! Can money, stock or approval be skipped?
- Does the new state claim something that has not happened yet?
- Is a history row written with who and why?
- Who takes a record out of this waiting state, and after how long? Counted from entering it?
- Does an end state still move? What if payment lands after cancelling?
- Do all lists, filters, reports, screens and other services know the new value? What about rows already in the middle?
- Can two statuses, or parent and child, contradict each other?
- Steps across services: saved, with an undo, and a visible stop when undoing fails?
- Bulk and import paths: same checks?

## Refute

Drop it when the shared function, a constraint or a lock covers it: quote it, and show this path uses it. A first status on insert is not a move. A migration that maps old values once is fine with a count before and after. Still open: Unconfirmed, with the test that settles it. Print every finding; note each question `found` or `looked, none`.
