# Tenant isolation review lens: domain `multi-tenant`

Read by `@security-auditor` on top of its own review. If `@tenant-isolation-reviewer` runs too, it owns the grade. Find what adds the tenant filter and which ORM calls it misses. The test for every line: *can any caller, today's or tomorrow's, make this return or change B's row for A?* If yes, it blocks, even with no such caller yet. **!** blocks the merge.

- **!** Is the tenant read from the request without a membership check?
- **!** Does a query, join, count, raw statement, upsert or bulk call leave the scoped path without naming the tenant?
- **!** Does a write take a parent or related id nobody checked for this tenant?
- **!** Does a new cache, lock, file, search or rate-limit key lack the tenant? Does the **clearing** call match it?
- **!** Does a new job, event, schedule or webhook run with no context, or with a tenant from its payload?
- **!** With no tenant in context, does it go on?
- **!** Can a client name a socket room or an export of another tenant?
- New table: `tenant_id NOT NULL`, foreign keys and uniqueness with it, an index that starts with it?
- Is a cross-tenant path separately named, guarded and logged?
- Does a message or status show that another tenant's record exists?
- A two-tenant test for the new read **and** the new write?

"The base usually filters it", "the id cannot be guessed" and "only admins call it" clear nothing; the scope quoted for this exact call at this ORM version does. Missing row policies alone are not a leak: grade them as the security pack's tenant pattern says.
