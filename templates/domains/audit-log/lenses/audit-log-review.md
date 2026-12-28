# Audit-log lens: domain `audit-log`

Read by `@security-auditor` on top of its own review. Say what could happen with no trace, or be changed unseen. No written retention or store is a finding. **!** blocks the merge.

- **!** Which sensitive actions does this add or move? Does **each** path (page, API, job, script) reach the writer?
- **!** Is the row in the change's transaction or outbox, awaited? What does a `catch` do?
- **!** Who owns the table, and what may the app role do? Do triggers cover update, delete **and truncate**?
- **!** Does any code flag, clean or cascade-delete these rows?
- **!** Do actor, tenant and time come from the server? Is the IP from a header anyone can set?
- **!** A secret, token or whole record in the changes, nested fields too?
- Are refusals recorded in a transaction that does not roll back with them?
- Can a second delivery double a row, or de-duplication drop a real one?
- Is there a chain, computed under a lock over a fixed form with a version, its head kept outside the database, checked on a schedule?
- Does the row name the person acted for?
- Is reading a permission, inside one tenant, and recorded?
- Does erasing a person keep the row? Does clean-up respect the written retention?
