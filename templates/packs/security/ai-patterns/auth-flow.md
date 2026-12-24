---
name: auth-flow
description: "Pattern: login, tokens, sessions, password reset and CSRF, done safely"
kind: ai-pattern
pack: security
---

# Pattern: Auth Flow

> **Hard rule** — Refresh tokens rotate on every use, are stored hashed, and a second use of an old one revokes the whole session family. The access token lives in memory; the refresh token in an `HttpOnly`, `Secure`, `SameSite=Strict` cookie.

**Use for** a web app with real users, several devices, and sessions that must end at once. **Not for** machine-to-machine calls (client credentials, workload identity) or calls inside a mesh (mTLS).

**Prove it with a `path:line`:** password-hash **parameters** (the algorithm's name proves nothing), the code that revokes the family on reuse, the session table, the reset token's life and single use.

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

- **Access token:** about 15 minutes, `sub`, `exp`, `iss`, `aud`, tenant. RS256 or ES256 between services, HS256 in one app. Every request verifies signature, algorithm, issuer and audience.
- **Session table:** user, family, token hash, issued, expires, revoked, address, device.
- **Logout, password change, pause and removal** revoke the sessions. An access token lives until it ends: accept that, or keep a revocation list.

## Password reset

Always answer 200. When the account exists: a random token, stored hashed, bound to the user, one hour, single use. The link's host comes from config, never from the request. Setting the new password burns the token and revokes every session.

## Password hashing

**The parameters are the control.** Pin them in config and take them from the OWASP Password Storage Cheat Sheet, read when you write the code: <https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html>. When this was written: Argon2id `m=19456, t=2, p=1` or more; bcrypt 10 as the floor (this pack asks for 12). bcrypt ignores what follows byte 72: cap the length, or two long passwords can match.

## MFA and passkeys

Required for admin and owner. Passkeys first, TOTP where they are not possible, backup codes hashed and used once. The server checks a passkey's challenge (single use), origin, RP ID, user-verified flag and sign counter, and that the credential belongs to that user. "Remember me" never skips the second step without a bound device.

## CSRF

Only for requests that a **cookie** authenticates, on every method that changes something. Use one:

- **Synchronizer token:** the framework's own, kept on the server.
- **Signed double-submit:** an HMAC over the session id. Without the signature **and** the session, anyone who can write a cookie from a sibling subdomain passes it. With a subdomain per tenant, use a `__Host-` cookie too.

`SameSite` and `Origin` are a second layer: `Lax` allows GET, siblings count as the same site, and `Origin` can be missing. Source: <https://cheatsheetseries.owasp.org/cheatsheets/Cross-Site_Request_Forgery_Prevention_Cheat_Sheet.html>.

## Forbidden

A refresh token stored plain or used twice. An access token in localStorage. A fast hash for passwords. An answer that tells whether an account exists.

`@auth-reviewer` checks this flow. The wider picture: `ai/patterns/zero-trust.md`.
