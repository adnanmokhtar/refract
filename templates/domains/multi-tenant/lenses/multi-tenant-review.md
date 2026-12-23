# Tenant isolation review lens: domain `multi-tenant`

> **Who reads this.** `@security-auditor`, when its brief names `lens: .claude/lenses/multi-tenant-review.md`. It adds to the reader's own review. If `@tenant-isolation-reviewer` runs too, it owns the grade.

Read the changed files whole and note everything wrong. Then find what adds the tenant filter and which ORM calls it misses. The test for every line: *can any caller, today's or tomorrow's, make this return or change B's row for A?* If yes, it blocks, even with no such caller yet. **!** blocks the merge.

- ! Is the tenant read from the request without a membership check?
- ! Does a query, join, count, raw statement, upsert or bulk call leave the scoped path without naming the tenant?
- ! Does a write take a parent or related id nobody checked for this tenant?
- ! Does a new cache, lock, file, search or rate-limit key lack the tenant? Does the clearing call match it?
- ! Does a new job, event, schedule or webhook run with no context, or with a tenant from its payload?
- ! With no tenant in context, does it go on?
- ! Can a client name a socket room or an export of another tenant?
- Does a new table have `tenant_id NOT NULL`, a key with the tenant in it, an index that starts with it, and uniqueness per tenant?
- Is a cross-tenant path separately named, guarded and logged?
- Does a message or status show that another tenant's record exists?
- Is there a two-tenant test for the new read **and** the new write?

## Refute

Drop it when you can quote the scope covering this exact call at this ORM version, or the written list that makes the data global. "The base usually filters it", "the id cannot be guessed" and "only admins call it" clear nothing. Missing row policies alone are not a leak: grade them as the security pack's tenant pattern says. Still open: Unconfirmed, with the two-tenant request that settles it. Print every finding; note each question `found` or `looked, none`.
