# SaaS B2B: anti-patterns

What an ordinary code review does not see.

## One customer sees another

- A query, export, search index, cache key, job, file link or socket channel without the workspace.
- The workspace id read from the request and trusted.
- The role checked and the record's owner not: admin of A deletes in B.
- A job with no workspace in its payload, running in whichever is set.
- After switching workspace, a cached list or permission from the last one.
- A session-level tenant setting left on a pooled connection.
- One customer's logo or mail domain on another's message.
- Support's log search across all customers.
- Customer data copied to test or staging.

## People and access

- An invitation that anyone holding the link may accept, or that works after it is revoked.
- Someone promotes themselves, or invites above their own role.
- The last owner removed.
- Removed or suspended, but the session, key or socket lives on.
- Single sign-on enforced, and password reset opens a side door.
- Trusting the email from any identity provider, without the domain check: takeover.
- SCIM "remove" that deletes the person's work.
- No way in when the provider is down.

## Billing

- State taken from the checkout return.
- Webhooks handled twice, or an old event overwriting a newer state.
- A seat removed and added in the same period, billed twice.
- Usage counted in memory, or counted twice on retry.
- Limits checked in the screen, or read-then-write so ten parallel calls pass.
- A plan edited in place, changing the price or features of everyone on it.
- Access cut the minute a card fails.
- A cancelled customer charged again.
- A trial that ends in silence, or in a charge nobody expected.

## Fairness between tenants

- One big import fills the queue for all.
- A limit per user, so a thousand users have a thousand times the limit.
- Averages that stay green while one customer is down.
- A test on small workspaces only: the largest has a thousand times the rows.

## Promises

- "Your data stays in the EU", while mail, logs, search or AI go elsewhere.
- Deleted, yet kept in backups with no end.
- An audit log that misses exports, impersonation or key use, or that staff can edit.
- A changed API field with no notice.
- Sub-processors added in silence.
- A key kept readable in the database.
