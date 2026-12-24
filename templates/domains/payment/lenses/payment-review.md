# Payment review lens: domain `payment`

> **Who reads this.** `@code-reviewer`, when its brief names `lens: .claude/lenses/payment-review.md`. It adds to the reader's own review; `/replay-charge` uses it too. Rows from the business pack (`pricing-rule-scan` §9, `ledger-scan` §3, `lifecycle-scan` §5) are confirmed or refuted, not graded twice.

Read the changed files whole and note everything wrong. Follow one payment with real numbers: click, provider, webhook, order, refund. Then put each question to every changed charge, webhook, refund and amount. **!** blocks the merge.

- ! Can a card number or security code reach our server, log or store?
- ! Where does the amount come from? Is it an integer with a currency all the way?
- ! Is the key stable for one attempt, saved before the call, and new for another card?
- ! Two tabs, two cards: what stops the second charge?
- ! Is a timeout or an unknown status shown as "failed"?
- ! Is an event used before its signature is checked? Does a repeat, or a crash half way, lose or double an effect?
- ! Can a late event undo a refund or cancellation?
- ! Do amount, currency and order match before anything is shipped?
- ! Can refunds, together or at once, exceed what was captured?
- ! Can one customer pay, read or refund another's order?
- ! Can someone mark it paid with no record?
- Is `requires_action` handled? For a renewal, with nobody present?
- Does a hold expire before capture?
- Can the buyer tell a decline from our outage? Does a fraud code leak?
- Does the comparison job see this new flow, and who hears when it stops?

## Refute

Drop it when the gateway, a unique key or the provider's documented behaviour at this API version covers it: quote it. "The provider handles duplicates" needs the key in the call. Tokens and last four digits are not card data. Still open: Unconfirmed, with the test-mode event that settles it. Print every finding; note each question `found` or `looked, none`.
