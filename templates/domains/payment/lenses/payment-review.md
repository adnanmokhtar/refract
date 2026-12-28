# Payment review lens: domain `payment`

Read by `@code-reviewer` on top of its own review; `/replay-charge` uses it too. Follow one payment with real numbers: click, provider, webhook, order, refund. **!** blocks the merge. Rows from the business pack (`pricing-rule-scan` §9, `ledger-scan` §3, `lifecycle-scan` §5) are confirmed or refuted, not graded twice.

- **!** Is the key stable for one attempt, saved before the call, and new for another card?
- **!** Two tabs, two cards: what stops the second charge?
- **!** Is a timeout or an unmapped status shown as "failed"?
- **!** A repeated event, or a crash between storing it and its effect: lost or doubled?
- **!** Can a late event undo a refund or cancellation?
- **!** Do amount, currency and account match before anything ships?
- **!** Can two refunds at once, pending ones counted, exceed what was captured?
- **!** Can staff mark it paid with no record?
- `requires_action` on a renewal, with nobody present?
- Does a hold expire before capture?
- Can the buyer tell a decline from our outage? Does a fraud code leak?
- Does the daily comparison see this new flow, and who hears when it stops?

"The provider handles duplicates" refutes only with the key visible in the call. Tokens and last four digits are not card data.
