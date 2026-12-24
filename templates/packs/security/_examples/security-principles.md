---
name: security-principles
kind: example
pack: security
---
<!-- generated-from: templates/packs/security/rules/security-principles.md
     Do not hand-edit: edit the source, then validate-pack-consistency.sh --recopy-apply. -->

# Security principles

## Must

- Every endpoint authenticates; a public one is marked. Authorization is a second check; one that throws denies.
- Tenant isolation enforced at the data layer, on every query.
- SQL by bind parameters only; an identifier, sort column or direction through a server allow-list.
- Validate every input, webhook, queue message and upload. Bind bodies through named fields, never whole onto an entity.
- Encode output by context. No raw HTML from data, even stored.
- A path from input is resolved, then checked inside its base folder, before opening. Uploads: magic bytes, size cap, generated name, outside the webroot.
- Passwords `argon2id` or `bcrypt`; tokens from a CSPRNG. JWT: signature, `exp`, `iss`, `aud`, pinned algorithm.
- Session cookies `HttpOnly`, `Secure`, `SameSite`, rotated on login; a CSRF token on their writes.
- Rate limits on login, reset and expensive routes. The server enforces step order. Audit log on privileged actions.
- Personal data: every sink known, erasure reaches all.
- TLS everywhere, HSTS, CSP without `'unsafe-inline'`.

## Must not

- `eval`, or a shell string, with input. Redirect to a URL from the request.
- Log passwords, tokens, cards, national IDs or health data. Commit a secret or store one unencrypted.
- An empty catch. A bypass flag in production. `Origin`, `Referer` or `User-Agent` as the only check.

Writing one of these controls: `.claude/templates/snippets/security-principles-full.md`.
