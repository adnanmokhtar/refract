# Admin lens: domain `admin`

Read by `@security-auditor` on top of its own review. Cite `path:line`; say who can do what to whom. An undeclared capability list, tenancy model or act-as policy is one.

## Checklist

**Who may**
- Does the handler check one named capability, or a flag that opens everything?
- Is the check on the server, for the API behind the page too?
- Do scope, tenant or permission come from the request?
- Does a generated panel, script or console skip the checks?

**What is recorded**
- Does each change write actor, target, before, after and reason in the same transaction?
- What happens when that write fails, or is not awaited?
- An effect outside the database: is the intent recorded first?
- Do the snapshots carry secrets or personal data?

**Acting as a user**
- Is it a new, short, narrow session, with a banner on every page?
- Which id do later rows carry? Are start and stop recorded?
- Can they change password, MFA, payout or consent while acting?

**What one click can do**
- Irreversible: is a fresh sign-in needed, and the target typed?
- Bulk: is the count capped where targets are resolved?
- Can the proposer approve? Does approval run on the same ids that were shown?

**Whose data**
- Is every read and write inside the target tenant? If wider: which capability, recorded where?
- Do lists mask personal data? Is each reveal recorded?

**The door**
- Named accounts and MFA? Does the admin session share an origin or cookie with the customer app?

## Severity

- **BLOCKER**: a flag as the only check, or none; a change with no audit row, or one not awaited; act-as recorded as the user, or with no end, scope or banner; irreversible with no fresh sign-in or typed target; bulk with no cap and no second person; tenant filter dropped in silence; raw personal data in a list; permission read from the request.
- **HIGH**: shared login, no MFA, shared session with the customer app; no reason or wider reach kept.
