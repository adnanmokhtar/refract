---
name: payment-integration
description: "Pattern: Payment integration (provider-agnostic adapter)"
kind: ai-pattern
---

# Pattern: Payment integration (provider-agnostic adapter)

**Use it** when you take or return money through a payment provider.

**Not** for movements inside your own books (ledger domain), chain settlement (confirmations, not event ids), or price previews that never charge.

## Shape

- `PaymentGateway`: `charge`, `capture`, `void`, `refund`, `fetch`, `verifyWebhook`. Feature code never imports the provider's SDK.
- `charge` answers one of: `succeeded`, `requires_action` (with what the client needs), `pending`, `declined` (with code), or throws `OutcomeUnknown`. Map **every** provider status. An unknown one is `pending` with an alert, never `declined`: treating "processing" as failed makes people pay twice.
- `payment_attempts`: order, amount, currency, method, status, provider id; at most one open per order (partial unique index).

## Money

`{ amountMinor, currency }` as integers. Adding two currencies throws. Digits differ: JPY 0, most 2, KWD and BHD 3. Providers have exceptions of their own, so the adapter uses the provider's table. Parse input as a decimal string: `19.99 * 100` is not 1999. Round once, by a written rule.

## Example: pay for an order

```ts
async function pay(orderId: string, methodId: string): Promise<ChargeResult> {
  const attempt = await db.tx(async (tx) => {
    const order = await tx.orders.lock(orderId, session.tenantId); // FOR UPDATE, caller may pay it
    if (order.status !== 'awaiting_payment') throw new NotPayable(order.status);
    const open = await tx.attempts.openFor(orderId);
    if (open) return open;                       // double click, second tab: same attempt, same key
    return tx.attempts.insert({ orderId, methodId, amount: order.total, status: 'open' });
  });                                            // committed: a crash from here on leaves a trace

  let r: ChargeResult;
  try {
    r = await gateway.charge({
      amount: attempt.amount, methodId: attempt.methodId,
      idempotencyKey: attempt.id,                // one attempt, one key, however often it runs
      metadata: { orderId, attemptId: attempt.id },
    });
  } catch (e) {
    if (e instanceof OutcomeUnknown) return { status: 'pending' }; // stays open; webhook or sweep settles it
    throw e;
  }
  await settle(attempt.id, r);                   // the webhook calls the same function
  return r;
}

async function settle(attemptId: string, r: ChargeResult) {
  await db.tx(async (tx) => {
    const a = await tx.attempts.lock(attemptId);
    if (r.status === 'succeeded') assertSameMoney(a.amount, r.amount);
    if (!tx.attempts.canMove(a.status, r.status)) return; // repeated or late: nothing happens
    await tx.attempts.move(a, r);
    if (r.status === 'succeeded') {
      await tx.orders.markPaid(a.orderId);       // only from awaiting_payment
      await tx.outbox.add('order.paid', { orderId: a.orderId }); // receipt and shipping, once
    }
  });
}
```

A decline closes the attempt, so another card opens a new one with a new key.

## The rest

- **Sweep**: every few minutes, `fetch` attempts open too long and settle them. It covers lost webhooks and unknown outcomes.
- **Authentication (3-D Secure)**: `requires_action` goes to the client and is no failure. Renewals are marked off-session; when the bank wants the person, ask them to come back.
- **Authorise and capture**: holds expire; read the date from the provider's answer. Capture what shipped. Nothing captured: void, do not refund.
- **Refund**: lock the order, insert the refund as `pending` (it already counts against the limit), call with its id as key, settle by webhook. A pending refund can still fail.
- **Provider dashboard**: refunds made there arrive by webhook. Handle them; do not assume nobody clicks.
- **Disputes**: money leaves at once. Hold further refunds, keep proof of delivery, watch the reply date.
- **Comparison**: the provider's balance transactions against attempts and refunds, by amount, for an overlapping window. Alert, never correct silently.

## Prove it

- Double click, two tabs, two cards: one charge.
- Kill the process after the provider call: the sweep settles it, no second charge.
- "Succeeded" delivered twice, and once after a refund: one receipt, still refunded.
- Decline, then another card: succeeds.
- Two refunds at once for the full amount: one.
