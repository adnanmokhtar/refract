# Ledger review lens: domain `ledger`

> **Who reads this.** `@code-reviewer`, when its brief names `lens: .claude/lenses/ledger-review.md`. It adds to the reader's own review. When `ledger-scan` (business pack) has rows for this scope, confirm or refute those rows instead of grading the same class twice.

Read the changed files whole and note everything wrong. Then open the schema: keys, triggers and grants of the ledger tables decide half of these answers. Put each question to every changed writer and every changed balance read. **!** blocks the merge.

- ! Does anything update or delete a posted entry, or cascade onto it?
- ! Can this path commit one leg without the other, or legs that do not sum to zero per currency?
- ! Is there float anywhere between the input and the column?
- ! Run it twice at once with the same cause: which unique key stops the second? Is the key stable across retries?
- ! Two debits together: where is the lock, and is the balance read after it, in the same transaction as the post?
- ! Does an account id come from the request without a check that it belongs to the session's tenant?
- Are several accounts locked in a fixed order?
- What does a negative amount do here?
- Is the debit and credit side right for this kind of account? Work one example with numbers.
- Is an exchange four legs with rate, source and time?
- Does a refund or void mirror the original legs, partial ones included?
- Does a new kind of posting enter the comparison job and the reports?

## Refute

Drop it when you can quote the constraint, trigger, lock or single posting service that covers it. "Retries are rare", "never seen a negative balance" and "it only fixes one row" clear nothing. Clearing and receivable accounts may go negative. Entries still marked draft may change. Still open: Unconfirmed, with the test that settles it. Give each finding the sequence with amounts. Print every one; note each question `found` or `looked, none`.
