---
name: webhook-flow
description: "Receiving and sending webhooks: raw-byte signature, repeats, what to answer, secret change, and switching off a failing address. Not for an internal event bus."
kind: pattern
pack: backend
---

# Pattern: Webhooks

> **Hard rule:** in: check the signature over the raw bytes, drop repeats, store or queue, then answer. Out: sign, let the receiver tell repeats apart, and never stop in silence.

## Receiving

1. The signature over the bytes as received, before any JSON parsing, compared in constant time; then the timestamp, within the provider's tolerance. Bad: `401`.
2. The provider's event id under a unique key. A repeat of an event that was stored but never queued must still be queued: store and queue in one step (outbox), or sweep.
3. Answer, then work in a job. Slow work before the answer makes the provider send again.

- The tenant comes from the signed payload, after the check.
- **Status**: never 2xx for an event you lost; never 5xx for a bad signature. Whether 4xx stops retries differs (Stripe retries every non-2xx; some never retry): read the provider's page and cite it.
- Events come twice and out of order: compare their time or sequence with what you hold.

## Sending

- Sign body plus time; the scheme is part of the contract. Send a stable `event.id`, a `version`, and a sequence; say in the docs that events repeat and may arrive out of order.
- **Changing a secret takes a period**: sign with both, tell receivers to accept either, show the end date, and watch who still uses the old one.
- **Switching off a failing address** tells its owner in the same step, better before it. Decide who switches it on, whether missed events are sent, and how often it may come back.
- A log per attempt (status, code, time) the owner can read and replay. The address given by a customer is checked against internal networks (SSRF, security pack). Back-off and dead letters: distributed-systems pack.
