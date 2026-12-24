# Audit-log lens: domain `audit-log`

Read by `@security-auditor` on top of its own review. Cite `path:line`; say what could happen with no trace, or be changed unseen. No written retention or store is a finding.

## Checklist

**Is it written?**
- Which sensitive actions does this diff add or move? Does each path (page, API, job, script) reach the writer?
- Are refusals and failures recorded, in a transaction that does not roll back with them?
- Is the row in the same transaction as the change, or in its outbox? Awaited? What does a `catch` do?
- Can a second delivery double it, or de-duplication drop a real one?

**Can it be changed?**
- Who owns the table, and what may the app role do? Do triggers cover update, delete and truncate?
- Does any code update, flag, clean or cascade-delete these rows?
- Is there a chain, computed under a lock, over a fixed form with a version? Is its head kept outside the database?
- Does something check the chain on a schedule, and alert?

**Does it say enough?**
- Actor, person acted for, action from the closed list, target, change, outcome, tenant, request id, IP?
- Do actor, tenant and time come from the server? Is the IP taken from a header anyone can set?

**Does it say too much?**
- Any secret, token, card number, or whole record in the changes? Is cleaning done before saving, nested fields too?

**Who reads it, how long?**
- Is reading a permission, inside one tenant, paged, and recorded?
- Does retention match what is written? Does erasing a person keep the row?
- Is it apart from the application log?

## Severity

- **BLOCKER**: a sensitive action with no row; row and change able to part; app role able to change rows; secret in a row; actor or time from the client; no way to see a change.
- **HIGH**: refusals lost; chain with no anchor; reads open or unrecorded; clean-up inside the retention time; log written through the application logger.
