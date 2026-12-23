---
name: admin-action
description: "Pattern: admin action, one capability, audited in the same transaction, safe act-as, capped bulk"
kind: ai-pattern
---

# Pattern: admin action

**Use it** for every screen or endpoint where staff read or change customer data, act as a user, or change many rows at once. **Not** for a customer working on their own data (ordinary permission checks), nor for jobs and webhooks (they have a service identity), nor for a read-only dashboard with no customer in it.

```ts
export async function withAdminAction<T>(ctx: AdminContext, a: AdminAction<T>): Promise<T> {
  if (!ctx.capabilities.has(a.capability)) throw new MissingCapability(a.capability);
  if (!a.reason?.trim()) throw new ReasonRequired(a.capability);
  if (ctx.actingAs && !ctx.actingAs.scope.has(a.capability)) throw new NotWhileActingAs(a.capability);
  if (a.irreversible) {
    if (Date.now() - ctx.lastSignInAt.getTime() > REAUTH_WINDOW_MS) throw new FreshSignInRequired();
    if (a.typedTarget !== a.targetName) throw new ConfirmationMismatch();
  }
  if (a.targetTenantId !== ctx.tenantId && !ctx.capabilities.has("tenants.cross_tenant_access"))
    throw new MissingCapability("tenants.cross_tenant_access");

  return db.transaction(async (tx) => {
    const before = await a.snapshot(tx);             // masked: no hashes, no card data
    const result = await a.apply(tx);
    await audit.record(tx, {                         // same transaction: both, or neither
      action: a.capability,
      actorId: ctx.staffId,                          // always the staff member
      onBehalfOf: ctx.actingAs?.userId ?? null,
      tenantId: a.targetTenantId, targetType: a.targetType, targetId: a.targetId,
      before, after: await a.snapshot(tx),
      reason: a.reason, requestId: ctx.requestId,
    });
    return result;
  });
}
```

## The parts the wrapper does not show

- **An effect outside the database** (payment provider, email) cannot roll back. Commit an audit row `requested` with an idempotency key, call, then record `done` or `failed`. A row left in `requested` is an alert.
- **Acting as a user.** `start` needs its own capability and a reason, creates a new session (never the user's cookie), read-only by default, and ends by itself in minutes. The banner comes from the session on the server, so a page cannot forget it. No acting-as inside acting-as.
- **Bulk.** `propose` resolves the filter to ids, stores ids and count, and changes nothing. `approve` needs another capability and another person, and runs on the stored ids. Over the cap: refused, not cut short. Each target gets its own audit row under one batch id, and a failed target is reported.
- **Reversible first.** Suspend or soft-delete with a grace period; the real purge is a later job.
- **Reading is an action too.** Revealing a masked field, exporting, or opening a tenant with the cross-tenant capability writes a row.
- **A registry** (capability, target type, irreversible, bulk cap, cross-tenant) lets the guards be derived, and a test can fail when a route is not in it.

## What goes wrong

| Seen | What it does |
|---|---|
| `if (user.is_admin)` | everybody holds everything |
| check in the page, none in the API | any signed-in user calls the route |
| change committed, then the audit write fails | an unrecorded change, answered with an error |
| `audit.record()` with no `await` | lost on a crash |
| `session.userId = target` | the customer "did" what support did |
| approval runs the filter again | the second person approved 40 rows, 4,000 changed |
| the generated admin panel | writes around every guard above |
| one login for the team | "admin" did it |

Rule: `.claude/rules/admin-backoffice-discipline.md`.
