---
name: auth-architecture
description: "Pattern: access control, identity once, one policy, every object loaded inside its owner's scope"
kind: ai-pattern
---

# Pattern: identity and access

**Use it** in any product with accounts, roles, tenants or API keys. **Not** for a public read-only service, nor for service-to-service calls (workload identity or mTLS).

Two layers. **Identity** turns a cookie or token into an `Actor`, once, at the edge. **Access** asks one policy about each action on each object. Feature code imports neither the JWT library nor the provider's SDK.

```ts
type Actor = { userId: string; tenantId: string; roles: Role[]; sessionId: string; signedInAt: Date };

// Global guard: every route is closed until it names an action, or says it is public.
class AccessGuard {
  async canActivate(ctx: Context): Promise<boolean> {
    if (ctx.meta("public")) return true;
    ctx.actor = await this.identity.from(ctx.request);        // signature, algorithm, iss, aud, exp, session alive
    const action = ctx.meta("action");
    if (!action) throw new RouteWithoutAction(ctx.route);     // closed, and a test fails on it too
    if (!this.policy.may(ctx.actor, action)) throw new Forbidden();
    return true;
  }
}

// The object: the scope is in the query, so another tenant's row is simply not found.
async getInvoice(id: string, actor: Actor) {
  const invoice = await this.invoices.findIn(actor.tenantId, id);
  if (!invoice) throw new NotFound();
  if (!this.policy.can(actor, "invoice.read", invoice)) throw new NotFound();   // owner rule inside the tenant
  return invoice;
}
```

## The choices

| Question | Server session | JWT |
|---|---|---|
| End it now | delete the row | short life, or a revocation list |
| A role changes | next request sees it | old role until the token ends |
| Read by many services | they share a store | each checks the signature |
| Fits | web apps, admin | APIs between services, mobile |

Write the choice in a decision record. For a web app, start with the session.

- **Two checks, both needed.** The guard knows the action, not the object; the query knows the object's owner.
- **Every door.** Pages, API, GraphQL field, socket message, file link, export, webhook, job started by a user. A new door often calls the repository without the policy.
- **Middleware by path** is easy to step around (case, encoding, a second slash, a new prefix). Keep the check beside the handler as well.
- **Refresh from two tabs.** Mark the token used with one conditional update. The second tab must get the same new pair, or a few seconds of grace, or honest users are signed out as thieves.
- **Leaked-password check**: send the first five characters of the SHA-1 to the range API, with a short timeout. If it is down, let the person through and log it.
- **bcrypt reads 72 bytes.** Cap the length, or use argon2id.

Sign-in, refresh, reset, MFA and CSRF in code: `ai/patterns/auth-flow.md`, from the security pack.

## What goes wrong

| Seen | What it does |
|---|---|
| `findById(params.id)` | change the number, read a stranger's row |
| detail scoped, list or export not | the same data, by another door |
| `Object.assign(user, body)` | `role: "admin"` in the body works |
| `jwt.decode()`, or no algorithm list | anyone writes their own token |
| sign-out only clears the cookie | the copied token still works |
| "No account with this email" | a list of your customers |
| provider's unverified email joins an account | take-over with a new account |

Rule: `.claude/rules/auth-discipline.md`.
