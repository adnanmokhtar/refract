# Integrations review lens: domain `integrations`

> **Who reads this.** `@operability-reviewer`, when its brief names `lens: .claude/lenses/integrations-review.md`. It adds to the reader's own review.

Read the changed files whole and note everything wrong. Then find the vendor client, the connection table and its keys, even when the diff does not touch them. Put each question to every changed call, write, handler and job. **!** blocks the merge.

- ! Is a token, key or signing secret stored or logged readable, a whole header or payload object included?
- ! Is the connection found by an id from the request, with no tenant from the session?
- ! Does a call skip the vendor client, or have no timeout?
- ! Is a create retried with no key the vendor honours?
- ! Is vendor data inserted without a unique key on the vendor's id?
- ! Is a webhook used before its signature is checked on the raw body?
- ! Does vendor JSON reach the store with no schema?
- Can two workers refresh one token together? Is a rotated refresh token saved? Does `needs_reauth` survive the throw?
- Is an event marked processed outside the transaction of its effect?
- Can an older update win over a newer one?
- Does a user wait on the vendor for something they did not ask for? Is a transaction open during the call?
- If this webhook never arrives, what repairs the row? Can that repair delete rows after a partial listing?
- When the vendor is down for an hour, what does the user see, what piles up, and who is told?

## Refute

Drop it when the client, a base class, the SDK's documented default at the locked version, or a unique key covers it: quote that line. "The endpoint needs login", "the URL is secret" and "the vendor is reliable" clear nothing. A single stateless lookup with a server-owned key needs no vault, upsert or comparison. Still open: Unconfirmed, with the test that settles it. Print every finding; note each question `found` or `looked, none`.
