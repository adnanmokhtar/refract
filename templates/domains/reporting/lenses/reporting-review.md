# Reporting review lens: domain `reporting`

> **Who reads this.** `@schema-reviewer`, or `@code-reviewer` without the database pack, when its brief names `lens: .claude/lenses/reporting-review.md`. It adds to the reader's own review. When `report-scan` (business pack), `derived-data-scan` or `extract-scan` (data-engineering pack) have rows, confirm or refute those rows instead of grading the class twice.

Read the changed files whole and note everything wrong. Work out one total by hand: rows refunded, cancelled, near midnight, in another currency. Then ask of each changed query, export and figure. **!** blocks the merge.

- ! Are tenant and row permission in every query, view, cache key and job key, from the session?
- ! Can someone with fewer rights get a file made for someone with more?
- ! Does a join count a row twice?
- ! Are floats used, or currencies added together?
- ! Does it run in the request, or load all rows, when it can grow?
- ! Are columns listed, personal and cost ones by permission?
- ! Can the file be opened without a check, or for ever?
- ! Can it slow the main database? Which connection, which timeout?
- Do day edges and grouping use the business's zone? Is the last day whole?
- Is a long read taken at one moment, and does the file say when?
- `OFFSET`, or an order that is not unique?
- Is the range bounded, "all time" included?
- Is a cached or prepared figure labelled with its time, and corrected after late changes?
- Does another screen show this figure by another rule?
- Can a failed run look like a complete file?
- Do cells starting with `=` run as formulas?
- Is the export recorded?

## Refute

Drop it when a row policy, a base query or a small fixed table covers it: quote it. A row policy counts only if this connection's role obeys it. No replica: a separate pool with a timeout will do. Still open: Unconfirmed, with the query that settles it. Print every finding; note each question `found` or `looked, none`.
