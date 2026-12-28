---
name: zero-trust
description: "Pattern: every boundary checks its caller; the network proves nothing"
kind: ai-pattern
pack: security
---

# Pattern: Zero-Trust Architecture

> **Hard rule** — Every service boundary authenticates its caller. "It is on the internal network" is never the reason a request is trusted.

For several services in a cloud, or a compliance duty. **The test:** for each boundary, what would someone already inside the network have to forge? "Nothing, they just call it" means there is no boundary.

## Boundaries

Each row needs a `path:line` for what is checked, and the probe run once.

| Boundary | Caller shows | Receiver checks | Probe |
|---|---|---|---|
| Internet → edge | session or token | signature, expiry, issuer, audience | an expired token → 401 |
| Service → service | workload identity (mTLS, SPIFFE, cloud IAM, signed token); a shared API key in an env var is not one | issuer, audience, caller on its list | a call from another pod → refused |
| Person → privileged action | session and a second factor | fresh proof for **this** action | an old session → refused |
| App → database | its own account | smallest grants; tenant scope applied by construction | a write with the read account → refused |
| Build → runtime | signed image, by digest | signature at admission | an unsigned image → refused |

## Order of work

1. **Before real traffic:** TLS, short tokens with refresh rotation, MFA for admins, secrets in a manager, **tenant scope in the base repository, not per query**, containers non-root and read-only.
2. **With the second service:** workload identity, default-deny network policy, audit log on privileged actions.
3. **Mature:** mTLS by a mesh, signed images checked at admission, row policies where the engine has them (`tenant-isolation.md § The below-app layer`).

One key for test and production, or a key that never expires, breaks all of it.
