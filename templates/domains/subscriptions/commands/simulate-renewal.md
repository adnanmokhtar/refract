---
description: "Use when asked to test, check or debug subscription billing: renewals, trials, failed payments, grace time, upgrades, downgrades or cancelling, or when a paying customer lost access or was charged twice. Reads the billing path, then plays a cycle against the local server and shows access after each step."
allowed-tools: [Read, Write, Grep, Glob, Bash]
---

# /simulate-renewal [<fixture>] [--fail] [--exhaust] [-u <local url>]

Plays a billing cycle and checks two things after each step: what the books say, and what the customer can open. Sibling of `/replay-charge`, which tests one payment.

## Stop if any of these fails

- The target is `localhost`, `127.0.0.1` or a named development host. Never production.
- Test keys and the development webhook secret; never print them.
- Fixtures hold no real customer. The subscription in them exists in the local seed; if not, say how to seed it.

## 1. Read the billing path first

Read whole: plan data, provider adapter, event job, access function and **every place that asks for access**, plan change, cancelling, reminders and grace, usage, revenue rows, daily comparison. Put `.claude/lenses/subscriptions-review.md` to them. Report every fault you see, even when the play passes. Say who bills: the provider, this code, or by mistake both.

## 2. Play

With Stripe use a **test clock**: it moves a test customer through months and sends real events. Else post recorded events from `test/fixtures/subscriptions/`, signed over the exact bytes with the current time. If this code asks the provider for the current state, its answer must be played too.

After each step read: subscription row, payments and invoices for the period, revenue rows, mails queued, and access as the API really gives it.

| Run | Step | Expected |
|---|---|---|
| plain | renewal paid | one payment, one invoice, next period, access |
| | the same event again; two at once | nothing changes |
| | events in the wrong order | same final state |
| | changed body or signature | 4xx, nothing changes |
| | "trial will end" | a mail; still a trial, no payment |
| | trial ends with and without a card | as the product says |
| `--fail` | renewal declined | grace date set, customer told, **access stays** |
| | next try declined, then paid | a second try is really made; one payment for the period; access; grace cleared |
| `--exhaust` | grace ends, all tries used | access ends in the API, in jobs and with an old token |
| | then pays | access back |
| if present | upgrade | right part amount, new features after payment |
| | downgrade | old plan until the end, then the new one |
| | cancel, take it back, cancel, end | access until the paid end |
| | usage sent twice, and late | counted once, in the right period |
| | refund, dispute | as the product says; credit note |

Time in our code: use its own clock setting, or change dates on the test rows and say so.

## Report

```
## /simulate-renewal: <PASS | FAIL | INCOMPLETE>   provider=<name, API version>   who bills=<…>   target=<url>
<step>  <fixture or clock date>  HTTP <status>  status <before → after>  payments=<n> invoices=<n> revenue=<n>  access=<what the API gave>  → <OK | FAULT>
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <who pays or loses what>. Fix: <…>
Not run: <step> · <why>
## What to do next
```

Only what you read back. Every fault has its own line, those found by reading too, worst first. INCOMPLETE when a step that applies was not run. Remove the rows you made, or say where they are.
