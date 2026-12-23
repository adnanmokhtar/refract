---
name: webhook-flow
kind: pattern
pack: backend
---

# Pattern: Webhooks

> **Hard rule:** in: check the signature over the raw bytes, drop repeats, store or queue, then answer. Out: sign, let the receiver tell repeats apart, and never stop in silence.

## Receiving

```ts
const raw = req.rawBody;                                            // the bytes, before any JSON parsing
if (!timingSafeEqual(hmac(raw, secret), signatureOf(req))) return reply(401);
if (Math.abs(now() - timestampOf(req)) > 300) return reply(401);    // the provider's tolerance
await db.insertIgnore('webhook_events', { provider, eventId });     // unique: a repeat is one row
await queue.add('webhook', { eventId });
return reply(202);
```

- Work after the answer, in a job. Slow work before it makes the provider send again.
- A repeat of an event that was stored but never queued must still be queued: store and queue in one step (outbox), or sweep.
- The tenant comes from the signed payload, after the check.
- **Status**: never 2xx for an event you lost; never 5xx for a bad signature. Whether 4xx stops retries differs (Stripe retries every non-2xx; some never retry): read the provider's page and cite it.
- Events come twice and out of order: compare their time or sequence with what you hold.

## Sending

- Sign body plus time; the scheme is part of the contract. Send a stable `event.id`, a `version`, and a sequence; say in the docs that events repeat and may arrive out of order.
- **Changing a secret takes a period**: sign with both, tell receivers to accept either, show the end date, and watch who still uses the old one.
- **Switching off a failing address** tells its owner in the same step, better before it. Decide who switches it on, whether missed events are sent, and how often it may come back.
- A log per attempt (status, code, time) the owner can read and replay. The address given by a customer is checked against internal networks (SSRF, security pack). Back-off and dead letters: distributed-systems pack.

## Detectors

1 parsed before checked, or checked over rebuilt JSON · 2 signature compared with `==` · 3 no time limit or repeat check · 4 work before the answer · 5 5xx for a bad signature, 2xx for a lost event · 6 switched off with no notice · 6b one signature only, so a secret cannot change · 7 unsigned, or no event id. **Not for** an internal event bus.
