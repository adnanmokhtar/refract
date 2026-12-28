# SaaS B2B: anti-patterns

## One customer sees another

The places left out: export, search index, cache key, job, file link, socket channel, support's log search.

- The role checked and the record's owner not: admin of A deletes in B.
- A job with no workspace in its payload, running in whichever is set.
- After switching workspace, a cached list or permission from the last one.
- **A session-level tenant setting left on a pooled connection.**
- One customer's logo or mail domain on another's message.
- Customer data copied to test or staging.

## People and access

- Trusting the email from any identity provider, without the domain check: takeover.

## Billing

- An old webhook event overwriting a newer state.
- A seat removed and added in the same period, billed twice.
- Limits read then written, so ten parallel calls pass.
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
