# Auth lens: domain `auth`

Read by `@security-auditor` on top of its own review. Cite `path:line`; say who gets what. Undeclared session choice or identity provider: a finding.

## Checklist

**Access**
- Is each new door closed by default? Which line refuses?
- Every id the caller sends: which line ties it to their tenant or ownership? Nested ids, lists, exports, files, sockets too?
- Can a body set role, tenant or owner? Does anything trust a role from the client?
- Is a check done only in the page?
- How long does a removed role or user keep working?

**Passwords**
- Which hash, with which parameters? Input cut at 72 bytes? Leaked ones refused?

**Sessions and tokens**
- New id at sign-in? Idle and absolute end? Does sign-out, a password change or removal end them on the server?
- Where is the token kept? Cookie flags? CSRF defence on each changing request?
- JWT: algorithm pinned, `iss`, `aud`, `exp` checked, or only decoded?
- Refresh: once only, marked in one conditional update, reuse ends the family, two tabs survive?

**Guessing**
- Limits on sign-in, reset, MFA and invite, by account and by address? Can a stranger lock a user out?
- Same words and time for unknown and wrong?

**Links and changes**
- Reset, invite, email change: random, hashed, short, once, bound to this user (and tenant)? Void after a password change? Host from settings?
- MFA backup codes: once, stored hashed?
- Is identity asked again before email, password or MFA changes? Is the new address proved, the old one told?

**Outside sign-in**
- PKCE, `state` and `nonce` checked? Redirect exact? Accounts joined on an unverified email?

**Traces**
- Any secret in logs? Are sign-ins, failures and changes recorded?

## Severity

- **BLOCKER**: an open door; an object without an owner check; client-side check only; fast or no hash; token in web storage; JWT not verified; guessing without limit; sign-out that ends nothing; reset link reusable or guessable; take-over by account joining.
- **HIGH**: accounts can be listed; refresh never rotates; no CSRF defence; no second ask on sensitive changes; `==` on secrets.
