---
description: "Use when asked to test, check or debug payment handling: charges, refunds, disputes or a provider's webhooks, before release or after a double charge or an order stuck unpaid. Reads the payment path, then replays recorded provider events against the local server and shows what changed in the database."
allowed-tools: [Read, Grep, Glob, Bash]
---

# /replay-charge [<event or fixture>]

Proves how payment code behaves when events repeat, arrive late or are forged, without moving money.

## Stop if any of these fails

- The target is `localhost`, `127.0.0.1` or a named development host. Never production.
- Keys are test keys and the webhook secret is the development one (check the prefix; never print them).
- Fixtures hold no real card, person or live id.

## 1. Read the payment path first

Read whole: gateway and adapter, attempt and order writes, webhook route and job, refund route, comparison job, tables with their unique keys. Put `.claude/lenses/payment-review.md` to them. Report every fault you can already see, even when the replay passes.

## 2. Replay

Fixtures live in `test/fixtures/payment/<event>.json`, recorded from the provider's test mode. None there: use the provider's own tool (for Stripe, `stripe listen --forward-to` and `stripe trigger`) or record one, with names and ids replaced.

For each event: note the rows before; sign the **exact bytes** you send, with the current time and the development secret (an old recorded signature is refused for its age); POST; wait for the job; read the rows again.

| Case | Expected |
|---|---|
| success for an open order | paid once; one receipt and one fulfilment job |
| the same event again, then twice at once | 2xx, nothing changes |
| changed body, wrong secret, old timestamp, no signature | 4xx, no row, no job |
| success **after** a refund or cancellation | order does not go back to paid |
| success with another amount or currency | not fulfilled, alert |
| failure, then success on a new attempt | paid |
| the worker stops between saving and effect | the next run finishes it |
| partial refund, second refund above the rest, failed refund | totals right, second refused, balance restored |
| dispute opened, won, lost | recorded; refunds held |
| unknown event type | 2xx, recorded, no crash |

Run the cases this project's flow has. Say which it has not.

## Report

```
## /replay-charge: <PASS | FAIL | INCOMPLETE>   provider=<name, API version>   target=<url>
<case>  <fixture>  HTTP <status> <ms>  rows: <before → after | no change (query)>  jobs: <…>  → <OK | FAULT>
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <what goes wrong, for whom, with which amount>. Fix: <in the project's own gateway or service>
Not run: <case> · <why>
## What to do next
```

Every row shows a status and a database line you really read. Every fault has its own line, those found by reading too, worst first. INCOMPLETE when a case that applies was not run. Afterwards remove the rows you made, or say where they are.
