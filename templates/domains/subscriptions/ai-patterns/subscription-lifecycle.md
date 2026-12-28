---
name: subscription-lifecycle
description: "Pattern: Subscription lifecycle (provider-driven state machine + derived entitlements)"
kind: ai-pattern
---

# Pattern: Subscription lifecycle (provider-driven state machine + derived entitlements)

For plans that renew, trials, seats, usage billing. One payment: the payment domain.

**Who bills.** Provider (Stripe Billing, Paddle, Chargebee), right for most: it renews, retries and invoices; you copy and give access, and never call `charge` for a renewal yourself. You: the calendar, retries, invoices and tax are yours, with the payment domain's attempt table and one success per period. The rest is for the first case.

| Yours | Access | Provider examples |
|---|---|---|
| `pending` | none | `incomplete` |
| `trialing` | plan | `trialing` |
| `active` | plan, `cancel_at_period_end` included | `active` |
| `past_due` | plan until grace ends | `past_due` |
| `paused` | none, or read only | paused |
| `ended` | until paid time ends, then none | `canceled`, `unpaid`, `incomplete_expired` |

At Stripe a cancelled subscription does not come back: returning means a new one. Taking back a planned cancellation before its date is only a flag.

**Follow the provider.** Any subscription or invoice event only says "look again": under a lock per subscription, fetch it, map it (an unknown status throws and alerts, nothing changed), keep the grace date already set, save, and put mails and seat limits in the outbox. The tenant comes from our own record of the customer. Compare status, plan, period and amount with the provider daily, and look for paying customers without access.

**Decide access once**: `trialing`, `active`, `past_due` within grace, or `ended` before `paidUntil`. Every guard, job and screen calls that function; the browser draws with its result, never decides. Provider unreachable: the last known state for a while.

- **`paidUntil`** is the end of the last period whose invoice was **paid**. The provider's current period moves on at renewal, paid or not: using it gives an `unpaid` customer a free month. It is empty after a refund or a dispute.
- Read the period's end where your API version puts it: recent Stripe versions keep it on the subscription item, not on the subscription.
- Plan contents are data with a version, so old customers keep what they bought. A new price for them needs the notice and consent their terms ask for.

## Changing plan

- **Up**: ask for a preview, show exactly that, apply with an idempotency key, open the new features when the payment succeeds. Stripe applies the change even if payment fails, unless you send `payment_behavior=pending_if_incomplete` with `proration_behavior=always_invoice`.
- **Down**: schedule at period end. Before it, say what will not fit (seats, projects). Decide once what happens to the extra: read only is kinder than deleted.
- **Part period**: `price × seconds left ÷ seconds in period`, multiply first, in integers, round once; what is left in the customer's favour is credit. A test compares it with the provider's preview.

## Failed renewal

Let the provider retry, and turn on its "needs authentication" mails. Yours: mail at the first failure with a link to change the card, a notice in the product, a last warning, then the end. A new card pays the open invoice at once.

## The rest

- **Usage** is counted once by an id per event, into the period it happened in; decide what late usage does.
- **Revenue**: one row per change, by the change's id; "subscription, period and type" loses a second upgrade in one month. Yearly plans count a twelfth per month; discounts lower it, taxes and one-off fees stay out. Never work out last month from today's table.
- **Trials**: say when it ends and what it will cost. One per email holds nobody; add card, company or phone.
- **Leaving** is no harder than joining: several countries forbid it.

Prove: `/simulate-renewal`, with `--fail` and `--exhaust`; a day's events delivered backwards; two upgrades in one month; a downgrade with an old token in hand; trial and price across the 31st and 29 February; the provider down for an hour.
