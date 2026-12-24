---
name: zero-trust
description: "Pattern: every boundary checks its caller; the network proves nothing"
kind: ai-pattern
pack: security
---

# Pattern: Zero-Trust Architecture

> **Hard rule** — Every service boundary authenticates its caller. "It is on the internal network" is never the reason a request is trusted.

**Use for** several services in a cloud, or a compliance duty (SOC 2, ISO 27001, HIPAA, PCI). **Not for** a static site, or a single-service prototype beyond tier 1.

**The test:** for each boundary, what would someone already inside the network have to forge? "Nothing, they just call it" means there is no boundary.

## Boundaries

Each row needs a `path:line` for what is checked, and the probe run once.

| Boundary | Caller shows | Receiver checks | Probe |
|---|---|---|---|
| Internet → edge | session or token | TLS, signature, expiry, issuer, audience | an expired token → 401 |
| Service → service | workload identity (mTLS, SPIFFE, cloud IAM, signed token) | issuer, audience, caller on its list | a call from another pod → refused |
| Person → privileged action | session and a second factor | fresh proof for **this** action | an old session → refused |
| App → database | its own account | smallest grants; tenant scope applied by construction | a write with the read account → refused |
| Build → runtime | signed image, by digest | signature at admission | an unsigned image → refused |

## Example

```ts
// Receiver: verifies the caller itself. A shared API key in an env var is not an identity.
const claims = await verifyJwt(bearer(req), { issuer: WORKLOAD_ISSUER, audience: 'billing', algorithms: ['RS256'] });
if (!ALLOWED_CALLERS.has(claims.sub)) throw new Forbidden();
```

## Order of work

1. **Before real traffic:** TLS everywhere, short tokens with refresh rotation, MFA for admins, secrets in a manager, **tenant scope in the base repository, not per query**, containers non-root and read-only.
2. **With the second service:** workload identity, default-deny network policy, audit log on privileged actions, dependency scan in CI, an SBOM per build.
3. **Mature:** mTLS by a mesh, short certificates, signed images checked at admission, and **row policies in the database where the engine has them**. No such engine feature: an accepted limit, see `tenant-isolation.md § The below-app layer`. Step 1's scope is needed either way.

## Forbidden

Trust in a VPN. Keys that never expire, or one key for test and production. One break that opens everything. An admin role where a smaller one would do. A privileged action with no audit row.

See `ai/patterns/auth-flow.md`, `ai/patterns/tenant-isolation.md`. Reviewed by `@security-auditor`.
