# Admin lens: domain `admin`

Read by `@security-auditor` on top of its own review. Say who can do what to whom. **!** blocks the merge.

- **!** Does the handler check one named capability, for the API behind the page too, or a flag that opens everything?
- **!** Does a generated panel, script or console go around the checks?
- **!** Is the audit row in the change's own transaction and awaited? What happens when it fails?
- **!** Acting as a user: a new session with end, scope and banner? Which id do later rows carry? Can they change password, MFA, payout or consent?
- **!** Irreversible: a fresh sign-in, and the target typed?
- **!** Bulk: counted where targets are resolved? Can the proposer approve? Does approval run on the ids that were shown?
- **!** Wider than one tenant: which capability, recorded where?
- **!** Raw personal data in a list?
- An effect outside the database: is the intent recorded first?
- Do audit snapshots carry secrets? Is each reveal, export and cross-tenant read recorded, with a reason?
- Named accounts, MFA? Does the admin session share an origin or cookie with the customer app?
