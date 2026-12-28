---
name: security-principles
kind: example
pack: security
---
<!-- generated-from: templates/packs/security/rules/security-principles.md
     Do not hand-edit: edit the source, then validate-pack-consistency.sh --recopy-apply. -->

# Security principles

## Must

- Every endpoint authenticates, or is marked public. Authorization is a second check; one that throws denies.
- Tenant isolation at the data layer, on every query.
- SQL by bind parameters; an identifier or sort through a server allow-list.
- Validate every input, webhook, queue message and upload. Bind named fields, never a whole body onto an entity.
- Encode output by context; no raw HTML from data, even stored.
- A path from input is resolved, then checked inside its base folder, before opening. Uploads: magic bytes, size cap, generated name, outside the webroot.
- Passwords `argon2id` or `bcrypt`; tokens from a CSPRNG. JWT: signature, `exp`, `iss`, `aud`, pinned algorithm.
- Session cookies `HttpOnly`, `Secure`, `SameSite`, rotated on login, with a CSRF token on writes.
- Rate limits on login, reset and expensive routes. The server enforces step order. Audit log on privileged actions.
- Personal data: every sink known, erasure reaches all.
- TLS everywhere, HSTS, CSP without `'unsafe-inline'`.

## Must not

- `eval`, a shell string or a redirect built from input.
- Passwords, tokens, cards, national IDs or health data in logs. A secret committed or stored unencrypted.
- An empty catch. A bypass flag in production. `Origin`, `Referer` or `User-Agent` as the only check.

Writing one of these controls: `.claude/templates/snippets/security-principles-full.md`.
