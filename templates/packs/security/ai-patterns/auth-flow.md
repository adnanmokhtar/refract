---
name: auth-flow
description: "Pattern: login, tokens, sessions, password reset and CSRF, done safely"
kind: ai-pattern
pack: security
---

# Pattern: Auth Flow

> **Hard rule** — Refresh tokens rotate on every use, are stored hashed, and a second use of an old one revokes the whole session family. The access token lives in memory; the refresh token in an `HttpOnly`, `Secure`, `SameSite=Strict` cookie.

For a web app with real users and sessions that must end at once. Not for machine-to-machine calls.

## Login and refresh

```ts
async login(email, password) {
  const user = await users.byEmail(email);
  const ok = await argon2.verify(user?.hash ?? DUMMY_HASH, password);   // same time for an unknown user
  if (!user || !ok || !user.active) throw new InvalidCredentials();      // one message for all three
  return issue(user, newFamily());                                       // new session id at login
}

async refresh(raw) {
  const row = await sessions.byHash(sha256(raw));
  if (!row || row.expiresAt < now()) throw new InvalidSession();
  if (row.revokedAt) { await sessions.revokeFamily(row.family); throw new InvalidSession(); }  // reuse
  const user = await users.byId(row.userId);
  if (!user.active) { await sessions.revokeFamily(row.family); throw new InvalidSession(); }
  if (!(await sessions.revokeIfLive(row.id))) throw new InvalidSession();  // one conditional update
  return issue(user, row.family);
}
```

- **Access token:** about 15 minutes; every request verifies signature, pinned algorithm, `iss`, `aud`, `exp`.
- **Logout, password change, pause and removal** revoke the sessions. An access token lives until it ends: accept that, or keep a revocation list.
- **Reset:** always answer 200. The token is random, stored hashed, bound to the user, one hour, single use. The link's host comes from config, never from the request. Setting the new password revokes every session.
- **MFA** for admin and owner. "Remember me" never skips the second step without a bound device.

## Password hashing

**The parameters are the control.** Pin them in config and take them from the OWASP sheet, read when you write the code: <https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html>. When this was written: Argon2id `m=19456, t=2, p=1` or more; bcrypt 10 as the floor (this pack asks for 12). bcrypt ignores what follows byte 72: cap the length, or two long passwords can match.

## CSRF

Only for requests that a **cookie** authenticates, on every method that changes something. The framework's own **synchronizer token**, or a **signed double-submit**: an HMAC over the session id. Without the signature **and** the session, anyone who can write a cookie from a sibling subdomain passes it; with a subdomain per tenant, use a `__Host-` cookie too.

`SameSite` and `Origin` are a second layer: `Lax` allows GET, siblings count as the same site, and `Origin` can be missing.

`@auth-reviewer` checks this flow.
