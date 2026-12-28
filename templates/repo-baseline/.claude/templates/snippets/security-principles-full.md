---
purpose: The security controls with their parameters, sources and edge cases. Read when writing or reviewing one of these controls.
---

# Security principles, in full

What `.claude/rules/security-principles.md` leaves out.

## Input and output

- **SQL carve-out.** Bind parameters cannot carry a table or column identifier, a sort column, `ASC`/`DESC`, or (most drivers) `LIMIT`/`OFFSET`: map those through a server allow-list in the query
  helper. Every `?sort=` endpoint lands here (OWASP *SQL Injection Prevention* § Defense Option 3: https://cheatsheetseries.owasp.org/cheatsheets/SQL_Injection_Prevention_Cheat_Sheet.html).
- **Untrusted sources** are wider than the body: URL fragment, `Referer`, `User-Agent`, a third-party API field, a WebSocket or `postMessage` payload, anything read back from storage, a message from
  "the previous service". `innerHTML` / `v-html` / `| safe` / `{{{ }}}` with any of them needs a vetted allow-list sanitizer.
- **Mass assignment:** a body bound whole lets a client set `role`, `tenant_id`, `price`.
- **Path traversal** (CWE-22, A01:2025): canonicalize, then re-check against the base directory before opening, on the read side as well as the store side. `../`, an absolute path, a symlink and an encoded
  separator all count; stripping `../` is not the check.
- **Uploads:** type by magic bytes, never the client's extension or MIME. → backend `file-upload`.
- **Open redirect** (CWE-601, A01:2025): `?next=`, `?returnUrl=`, `?redirect=` accept a validated relative path or an index into a server allow-list. On an OAuth client an open one leaks authorization codes
  (OAuth 2.1 § 2.3.1).
- **Commands:** the array-argument spawn API, never a shell string.

## Identity and sessions

- Password hashing: the parameters are the control, not the algorithm's name → `ai/patterns/auth-flow.md` § Password hashing. Never `md5`, `sha1`, `sha256`.
- Session ids, reset and verification tokens, nonces and salts come from the CSPRNG, never `Math.random`, a timestamp or a counter.
- JWT: reject `alg: none`; check signature, `exp`, `iss`, `aud` on every request.
- Cookies: `SameSite=Lax`, `Strict` for sensitive flows. Rotate the session id on login **and** on a privilege change.
- CSRF: a synchronizer token (the framework's own) or a **signed** double-submit bound by HMAC to the session. Anyone who can write a cookie on a sibling subdomain bypasses the naive double-submit.
  → `ai/patterns/auth-flow.md` § CSRF.
- `Origin` is defence in depth, since page JS cannot forge it; never the only gate.
- MFA (TOTP, RFC 6238, or WebAuthn) enforced for admins, offered to all.

## Data, transport and abuse

- Tenant filter applied automatically at the data layer, never opted into per query.
- API keys, OAuth tokens and payment credentials: encrypted at rest with KMS-managed keys. Secrets in a manager, rotated on suspected compromise.
- Logs: last 4 digits or a hash.
- Personal data: each field's sinks (store, log, analytics, third-party egress) known and consented; erasure reaches every sink; cross-border transfer checked against the *configured* regime. Flow and law:
  `@data-privacy-reviewer`; tagging, TTL, cascade, at rest: database `data-retention-pii`.
- TLS service to service too. HSTS `max-age >= 31536000; includeSubDomains; preload`: one year is the preload list's minimum (https://hstspreload.org), and without preload the first visit is unprotected.
  CSP also without `'unsafe-eval'` on production scripts.
- Rate limits per IP, user **and** tenant. A step that is harmful when scripted needs anti-automation beyond a limiter.
- Audit log: actor, target, before and after, IP, timestamp; on role changes, payment changes, data exports.
- Block on critical CVEs with the package manager's own auditor plus a cross-language scanner, triaged by CVSS **+ EPSS + CISA KEV**.
- Threat-model a feature touching auth, payments or PII before code.

CI enforcement belongs to `/security-audit` and `/dependency-vuln-check`.
