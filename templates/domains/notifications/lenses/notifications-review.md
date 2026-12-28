# Notifications review lens: domain `notifications`

Read by `@operability-reviewer` on top of its own review; `/test-notification` uses it too. Read each changed template's text, its trigger and its category together. **!** blocks the merge.

- **!** Does anything call a provider outside the send service?
- **!** Is the category honest? "We miss you" after an order is marketing.
- **!** Consent and suppression checked just before the send, for this address and channel?
- **!** Does marketing lack an unsubscribe link, the one-click headers or its own sender?
- **!** Does a push, text, subject or preview show an amount, address, order number or diagnosis?
- **!** Can a retry, a repeated event or a crash after sending send it twice?
- **!** Is a link built from the request's host, or user text unescaped in HTML?
- What stops ten thousand messages to one person, or a loop over all users?
- What happens on a timeout, when it may have been sent?
- Provider's webhook: verified, every record of the batch handled, status never moved backwards?
- Does marketing fall back to another channel? Does a reset go to an unverified number?
- Is there text for every language the template claims? A missing field?
- Is it sent at three in the morning for the reader?
- Would anyone notice if this template stopped being delivered?

Codes, receipts and security alerts need no opt-out. "Provider accepted" does not mean delivered. Which consent a country needs is Unconfirmed unless the project wrote it down.
