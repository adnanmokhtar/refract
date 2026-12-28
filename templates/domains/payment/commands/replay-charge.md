---
description: "Tests payment handling by replaying recorded provider events on the local server and reading what changed in the database. For charges, refunds, disputes or webhooks before release, or after a double charge or an order stuck unpaid. Moves no money."
allowed-tools: [Read, Grep, Glob, Bash]
---

# /replay-charge [<event or fixture>]

Proves how payment code behaves when events repeat, arrive late or are forged.

**Stop unless** the target is `localhost`, `127.0.0.1` or a named development host, never production; the keys are test keys and the webhook secret the development one (check the prefix, never print them); fixtures hold no real card, person or live id.

First read the payment path, attempt to refund, against `.claude/lenses/payment-review.md`. A fault you can see is reported even when the replay passes.

Fixtures: `test/fixtures/payment/<event>.json`, recorded in the provider's test mode. None: the provider's own tool (Stripe: `stripe listen --forward-to`, `stripe trigger`), or record one with names and ids replaced. Sign the **exact bytes** you send with the current time: an old recorded signature is refused for its age. Note the rows, POST, wait for the job, read the rows again.

| Case | Expected |
|---|---|
| success for an open order | paid once; one receipt, one fulfilment job |
| same event again, then twice at once | 2xx, nothing changes |
| changed body, wrong secret, old timestamp, no signature | 4xx, no row, no job |
| success **after** a refund or cancellation | not paid again |
| success with another amount or currency | not fulfilled, alert |
| failure, then success on a new attempt | paid |
| worker stops between saving and effect | the next run finishes it |
| partial refund, a second above the rest, a failed refund | second refused, balance restored |
| dispute opened, won, lost | recorded; refunds held |
| unknown event type | 2xx, recorded |

## Report

```
## /replay-charge: <PASS | FAIL | INCOMPLETE>   provider=<name, API version>   target=<url>
<case>  <fixture>  HTTP <status> <ms>  rows: <before → after | no change (query)>  jobs: <…>  → <OK | FAULT>
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <what goes wrong, for whom, with which amount>. Fix: <in the project's own gateway or service>
Not run: <case> · <why>
## What to do next
```

Every row shows a status and a database line you really read; faults worst first. INCOMPLETE when a case this project's flow has was not run. Remove the rows you made, or say where they are.
