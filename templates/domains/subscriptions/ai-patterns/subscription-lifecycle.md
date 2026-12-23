---
name: subscription-lifecycle
description: "Pattern: Subscription lifecycle (provider-driven state machine + derived entitlements)"
kind: ai-pattern
---

# Pattern: Subscription lifecycle (provider-driven state machine + derived entitlements)

**Use it** for plans that renew, trials, seats, usage billing.

**Not** for one payment (payment domain), or for access given by role with no money behind it.

## Choose who bills

| Provider bills (Stripe Billing, Paddle, Chargebee) | You bill |
|---|---|
| it renews, retries and invoices; you copy and give access | you run the calendar, retries, invoices, tax |
| never call `charge` for a renewal yourself | the payment domain's attempt table, one success per period |

The rest is for the first case, which is right for most.

## States

| Yours | Access | Provider examples |
|---|---|---|
| `pending` | none | `incomplete` |
| `trialing` | plan | `trialing` |
| `active` | plan, `cancel_at_period_end` included | `active` |
| `past_due` | plan until grace ends | `past_due` |
| `paused` | none, or read only | paused |
| `ended` | until paid time ends, then none | `canceled`, `unpaid`, `incomplete_expired` |

At Stripe a cancelled subscription does not come back: returning means a new one. Taking back a planned cancellation before its date is only a flag.

## Example: follow the provider, decide access once

```ts
// Job for any subscription or invoice event. The event only says "look again".
async function sync(providerSubId: string) {
  await locks.with(`sub:${providerSubId}`, async () => {
    const p = await gateway.getSubscription(providerSubId);      // the truth now, whatever order events came in
    await db.tx(async (tx) => {
      const old = await tx.subs.byProviderId(providerSubId);
      const now = toLocal(p);                                    // unknown status: throws, alert, nothing changed
      if (now.status === 'past_due') now.graceUntil = old?.graceUntil ?? addDays(p.dueAt, GRACE_DAYS);
      await tx.subs.upsert(now);                                 // tenant comes from our own record of the customer
      await tx.outbox.addAll(changes(old, now));                 // mails, seat limits; keyed by what changed
    });
  });
}

export function accessOf(s: Subscription | null, now: Date): Access {
  if (!s) return FREE;
  const paid =
    s.status === 'trialing' || s.status === 'active' ||
    (s.status === 'past_due' && s.graceUntil !== null && now < s.graceUntil) ||
    (s.status === 'ended' && s.paidUntil !== null && now < s.paidUntil);
  return paid ? planVersion(s.planVersionId).access : FREE;
}
```

Every guard, job and screen calls `accessOf`. The browser gets its result to draw with, never to decide with. Cache for a short time and clear on `sync`.

Read the period's end where your API version puts it: recent Stripe versions keep it on the subscription item, not on the subscription.

`paidUntil` is the end of the last period whose invoice was **paid**. The provider's current period moves on at renewal, paid or not: using it gives an `unpaid` customer a free month. It is empty after a refund or a dispute. A subscription that never paid has none.

## Changing plan

- **Up**: ask for a preview, show it, apply with an idempotency key, open the new features when the payment succeeds, not when the button is pressed. Stripe applies the change even if payment fails, unless you send `payment_behavior=pending_if_incomplete` with `proration_behavior=always_invoice`.
- **Down**: schedule at period end. Before it, say what will not fit (seats, projects). Decide once what happens to the extra: read only is kinder than deleted.
- **Part period**: `price × seconds left ÷ seconds in period`, multiply first, in integers, round once. A test compares it with the provider's preview.
- Two people change the plan together: lock by subscription.

## Failed renewal

Let the provider retry, and turn on its "needs authentication" mails. Yours: mail at the first failure with a link to change the card, a notice in the product, a last warning, then the end. Retries stop for a card that can never work. A new card pays the open invoice at once.

## Revenue figures

Write one row per change `(change id, before, after, difference per month, currency, when)`. Yearly plans count as a twelfth per month. Discounts lower it, taxes and one-off fees stay out. Never work out last month from today's table.

## Prove it

- `/simulate-renewal`, with `--fail` and `--exhaust`.
- Deliver a day's events backwards: same final state.
- Upgrade twice in one month: two revenue rows, right amounts.
- Downgrade with an old token in hand: refused after the date.
- Trial, plan and price across the 31st and 29 February.
- Provider down for an hour: nobody loses access.
