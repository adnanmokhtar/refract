---
name: admin-action
description: "Pattern: admin action, one capability, audited in the same transaction, safe act-as, capped bulk"
kind: ai-pattern
---

# Pattern: admin action

For every screen or endpoint where staff read or change customer data, act as a user, or change many rows at once. Jobs and webhooks have a service identity and are not this.

**One wrapper**, `withAdminAction(ctx, action)`, so no handler can forget a step: capability held → reason given → allowed while acting as a user → for the irreversible, a recent sign-in and the target's name typed → the cross-tenant capability when the target's tenant is not one's own → then one transaction with snapshot before (masked), the change, snapshot after, and the audit row (staff member, `onBehalfOf`, tenant, target, reason, request id). Store: `.claude/rules/audit-log-discipline.md`.

What the wrapper does not solve:

- **An effect outside the database** (payment provider, email) cannot roll back. Commit an audit row `requested` with an idempotency key, call, then record `done` or `failed`. A row left in `requested` is an alert.
- **Acting as a user.** Its own capability and reason, read-only by default, ends by itself in minutes, start and stop audited, none inside another. The banner comes from the session on the server, so no page can forget it.
- **Bulk.** `propose` resolves the filter to ids, stores ids and count, changes nothing. `approve` needs another capability and another person and runs on the stored ids: run again, the filter approved for 40 rows changes 4,000. Over the cap is refused, not cut short. Each target has its own audit row under one batch id, and a failed one is reported.
- **Reversible first**: suspend or soft-delete with a grace period; the purge is a later job.
- **Reading is an action too**: revealing a masked field, exporting, or opening another tenant writes a row.
- **The admin session** has an origin and cookie apart from the customer app, so a script injected there cannot reach it.
- **A registry** (capability, target type, irreversible, cap, cross-tenant) lets the guards be derived and a test fail on a route that is not in it.
