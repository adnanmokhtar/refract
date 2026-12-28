---
name: webhook-receiver
description: "Pattern: Inbound webhook flow (verify → dedupe → process)"
kind: ai-pattern
---

# Pattern: Inbound webhook flow (verify → dedupe → process)

For every message a provider posts to you.

```
raw bytes → signature and time → one row per event (unique key) → 2xx
                                         ↓
                                   job: status 'new' → work → 'done' | 'failed', tried again
daily: provider's list compared with our rows
```

- **Route**: raw body kept for this path only, size limit before reading. Verify against the current **and** the previous secret, so a change loses nothing; one secret per environment. An id used to choose the secret is only a hint until the signature fits. Failure: 401 and a log line without the body or signature.
- **Verify** with the provider's library where there is one. Most sign the body with a shared secret; Twilio signs the address and form fields; some use a public key. By hand: HMAC over the raw buffer, equal length, then the platform's constant-time compare.
- **Store**: split the batch (some send many in one), `ON CONFLICT DO NOTHING` with status `new`, then enqueue; a failed enqueue is harmless, the sweep finds the row.
- **Work**: claim with a lease (`new` or `failed` → `working`); find the tenant from our record of the account, none means parked with an alert; run as that tenant; mark `done` **in the same transaction as the effect**. Calls to others go through the outbox with a key. For state, ask the provider what is true now, or compare times.
- **Sweep**: rows that stay `new`, or `working` past their lease. After the last try: `dead`, an alert with an owner, and a button to run it again.
- Work in the request only when it is one short write in the same transaction as the event row.
- A test event is told from a live one by the provider's flag.

| Case | Answer |
|---|---|
| bad or missing signature, too old | 401 |
| seen before | 200 |
| unknown type, unknown tenant, our own error later | 200, stored |
| cannot store | 5xx |
| the set-up question some ask (`GET` with a challenge) | the challenge, if the token fits |

| Provider | Key |
|---|---|
| Stripe | `event.id` |
| GitHub, which does not retry | `X-GitHub-Delivery` |
| Shopify | `X-Shopify-Webhook-Id` (`Event-Id` is shared by several deliveries) |
| Slack | `event_id` |
| WhatsApp message | `messages[].id` |
| WhatsApp delivery notice | `statuses[].id` **and** `status` |
| Twilio status callback | `MessageSid` and `MessageStatus` |

Read the provider's current page for its signing scheme, time limit for an answer, and retries. They change.

## Sending webhooks

Sign body and time, with a secret per customer; an id that stays the same on retries. Refuse addresses inside your own network, checked again at sending; do not follow redirects. Retry with growing gaps, stop after a written limit, tell the customer, let them send again.

Prove: `/simulate-webhook`, also with `--tamper`; the same event twenty times at once; the worker killed in the middle; "shipped" before "paid"; the secret changed with traffic running; the queue stopped, an event posted, the queue started.
