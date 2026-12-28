---
name: auth-architecture
description: "Pattern: access control, identity once, one policy, every object loaded inside its owner's scope"
kind: ai-pattern
---

# Pattern: identity and access

**Identity** turns a cookie or token into an `Actor`, once, at the edge. **Access** asks one policy about each action on each object. Feature code imports neither the JWT library nor the provider's SDK.

- **A global guard**: a route is closed until it names an action or says it is public; one with neither throws, and a test fails on it.
- **Two checks, both needed.** The guard knows the action, not the object; the query knows the object's owner. Load inside the tenant (`findIn(actor.tenantId, id)`), then ask the policy about the object; both answer 404.
- **Every door**: pages, API, GraphQL field, socket message, file link, export, webhook, job started by a user. A new door often calls the repository without the policy.
- **Middleware by path** is stepped around by case, encoding, a second slash or a new prefix: keep the check beside the handler as well.

| Question | Server session | JWT |
|---|---|---|
| End it now | delete the row | short life, or a revocation list |
| A role changes | next request sees it | old role until the token ends |
| Fits | web apps, admin | APIs between services, mobile |

Write the choice in a decision record. For a web app, start with the session.

- **Refresh from two tabs.** Mark the token used with one conditional update. The second tab gets the same new pair, or a few seconds of grace, or honest users are signed out as thieves.
- **Passwords**: argon2id or bcrypt with `THR-PASSWORD-HASH`; bcrypt reads 72 bytes, so cap the length. Where it is the only factor, 15 characters or more and no composition rules (NIST SP 800-63B-4). Leaked ones: send the first five characters of the SHA-1 to the range API, short timeout; if it is down, let the person through and log it.
- **Ask again** before changing email, password or MFA, or showing a secret.

Sign-in, refresh, reset, MFA and CSRF in code: `ai/patterns/auth-flow.md`, from the security pack.
