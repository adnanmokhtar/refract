---
name: payment-integration
description: "Pattern: Payment integration (provider-agnostic adapter)"
kind: ai-pattern
---

# Pattern: Payment integration (provider-agnostic adapter)

For money taken or returned through a provider. Movements inside your own books: the ledger domain.

## Order of things

1. One transaction: lock the order, check this caller may pay it, return the open attempt if there is one, else insert it. Commit, so a crash from here on leaves a trace.
2. Charge with the attempt's id as key. A decline closes the attempt; another card opens a new one with a new key.
3. **One `settle(attempt, result)`** for the direct answer, the webhook and the sweep: lock, compare amount and currency, move from allowed states only, and write the outbox row for receipt and shipping in the same transaction.
4. **A sweep** every few minutes asks the provider about attempts open too long. It covers lost webhooks and unknown outcomes.

Webhooks: store under a unique `(provider, event_id)`, process from a job, each effect safe to repeat (webhook domain). Our own paying endpoints take an `Idempotency-Key`, stored per caller with a hash of the body: same key with another body is refused.

## Facts

- The adapter maps **every** provider status to `succeeded`, `requires_action`, `pending`, `declined`, or throws `OutcomeUnknown`. One it does not know is `pending` with an alert.
- A retry with the same key is safe only while the provider holds it (Stripe v1: at least 24 hours). Later the same key charges again: ask first.
- Digits differ: JPY 0, most 2, KWD and BHD 3, and providers have exceptions, so use the provider's table. `19.99 * 100` is not 1999: parse a decimal string.
- `requires_action` is no failure. On a renewal nobody is there: ask the person to come back.
- Holds expire on the date in the provider's answer. Nothing captured: void, do not refund.
- A pending refund counts against the limit and can still fail. Refunds made in the provider's dashboard arrive by webhook.
- A dispute takes the money at once: hold further refunds, keep proof of delivery, watch the reply date. Disputes come months later, so a deleted customer is masked, never their charges.
- Lost, stolen or suspected-fraud codes: tell the buyer only "declined".
- Open payment forms are used to test stolen cards: limit tries per card, person and address.
- Compare daily with the provider's balance transactions, by amount, fees and disputes included, over an overlapping window. Alert, never correct silently; alert too when the job did not run.

## Prove it

Kill the process after the provider call: the sweep settles it, no second charge. "Succeeded" twice, and once after a refund: one receipt, still refunded. Two full refunds at once: one.
