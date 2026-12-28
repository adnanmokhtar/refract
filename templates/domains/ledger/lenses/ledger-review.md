# Ledger review lens: domain `ledger`

Read by `@code-reviewer` on top of its own review. When `ledger-scan` (business pack) has rows for this scope, confirm or refute them instead of grading the same class twice. Open the schema first: keys, triggers and grants of the ledger tables decide half of these answers. Give each finding its sequence with amounts. **!** blocks the merge.

- **!** Does anything update or delete a posted entry, or cascade onto it?
- **!** Can this path commit one leg without the other, or legs that do not sum to zero per currency?
- **!** Run it twice at once with the same cause: which unique key stops the second? Is the key stable across retries?
- **!** Two debits together: is the balance read **after** the lock, in the post's own transaction?
- **!** Is an account id from the request checked to be the session's tenant's?
- **!** Float anywhere between the input and the column?
- Several accounts: locked in a fixed order?
- What does a negative amount do here?
- Is the debit and credit side right for this kind of account? Work one example with numbers.
- An exchange: four legs, with rate, source and time?
- Does a refund mirror the original legs, partial ones included?
- Does a new kind of posting enter the comparison job and the reports?

Clearing and receivable accounts may go negative. Entries still marked draft may change. "Retries are rare" and "it only fixes one row" clear nothing.
