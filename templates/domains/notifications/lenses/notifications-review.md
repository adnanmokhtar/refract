# Notifications review lens: domain `notifications`

> **Who reads this.** `@operability-reviewer`, when its brief names `lens: .claude/lenses/notifications-review.md`. It adds to the reader's own review. `/test-notification` uses it too.

Read the changed files whole and note everything wrong. Read each changed template's text, what triggers it and its category together. Then put each question to every changed send, template and provider webhook. **!** blocks the merge.

- ! Does anything call a provider outside the send service?
- ! Is the category honest? "We miss you" after an order is marketing.
- ! Are consent and suppression checked just before the send, for this address and channel?
- ! Does marketing lack an unsubscribe link, the one-click headers or its own sender?
- ! Does a push, text, subject or preview show an amount, address, order number or diagnosis?
- ! Does a request wait for the provider?
- ! Can a retry, a repeated event or a crash after sending send it twice?
- ! Is user text put into HTML unescaped, or a link built from the request's host?
- What stops ten thousand messages to one person, or a loop over all users?
- What happens on a timeout, when it may have been sent?
- Is the provider's webhook verified, every record handled, and status never moved backwards?
- Does marketing fall back to another channel? Does a reset go to an unverified number?
- Is there text for every language the template claims? What happens when a field is missing?
- Is it sent at three in the morning for the reader?
- Would anyone notice if this template stopped being delivered?

## Refute

Drop it when the service, worker or template registry covers it at a line you can quote, or the provider documents the behaviour at this API version. Codes, receipts and security alerts need no opt-out. "Provider accepted" does not mean delivered. Which consent a country needs is Unconfirmed unless the project wrote it down. Print every finding; note each question `found` or `looked, none`.
