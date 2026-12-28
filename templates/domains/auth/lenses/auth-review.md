# Auth lens: domain `auth`

Read by `@security-auditor` on top of its own review. Say who gets what. Undeclared session choice or identity provider: a finding. **!** blocks the merge.

- **!** Is each new door closed by default? Which line refuses?
- **!** Every id the caller sends, nested ones too: which line ties it to their tenant or ownership? Lists, exports, files, sockets?
- **!** Can a body set role, tenant or owner?
- **!** How long does a removed role, member or device keep working? Can refresh revive it?
- **!** Do sign-out, password change and removal end sessions on the server?
- **!** Reset, invite, email change: hashed, once, bound to user and tenant, void after a password change, host from settings?
- **!** Are accounts joined on an unverified email?
- Refresh: marked by one conditional update? Do two tabs survive?
- Limits by account **and** address on reset, MFA and invite too? Can a stranger lock a user out?
- Same words **and time** for unknown and wrong?
- Password input cut at 72 bytes? Leaked ones refused?
- Is identity asked again before email, password or MFA changes, the new address proved, the old one told?
- A CSRF defence on each cookie-signed change?
