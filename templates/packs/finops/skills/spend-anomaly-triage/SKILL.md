---
name: spend-anomaly-triage
description: "Finds why a cloud bill jumped or keeps creeping up: splits the change into price, amount and mix, finds the first day, then tests each suspect (deploy, flag, job, expired discount). Needs a daily billing export."
kind: skill
pack: finops
allowed-tools: [Read, Grep, Glob, Bash]
---

# spend-anomaly-triage

"Service X went up" is where it happened, not why. The cause is nearly always something someone did on one day, and each suspect needs a cheap test that settles it.

**Stop**, with the ledger line, when there is no daily export or it is a billing effect (step 1). With no deploy or flag history, go on but name no cause. If nobody ever stated what was expected, call it a discovery, not an anomaly.

## Steps

1. **Rule out the bill itself:** an upfront purchase, a support fee, a credit that ended, a refund, a month boundary, tax, currency, a price change at the provider.
2. **Split the change.** `python3 -I .claude/skills/unit-cost-probe/scripts/bill-lane.py` `columns <export>`, then `split <export> --base YYYY-MM --cur YYYY-MM --by sku`. **Rate:** same use, new price (→ `commitment-coverage`). **Usage:** more of the same. **Mix:** the same need on a dearer SKU, often by accident, and invisible in a service total. A large unexplained part is itself the finding.
3. **Find the place:** account → service → **usage type** → region → tag, then the **first day** (or hour) at the new level. A slow creep: the day the slope changed. Compare like weekdays.
4. **Suspects**, ranked by how exactly the time fits, not by how likely the story sounds: a deploy or flag · traffic up by the same share · a job or backfill (spend only on run days) · a retention change (a steady climb, not a step) · a commitment that ended (the end date is the step) · a provider price (unit price moved, use did not) · retries or failover in an incident · an environment created that day.
5. **Run the cheapest test** for the first suspect. Not possible: `CORRELATED, UNCONFIRMED`. The nearest deploy alone proves nothing.
6. **Improve the alert.** Did one fire, how late, what would have caught it? Without this it comes back.

## Report

```
## spend-anomaly-triage: <scope>, <date>
Ruled out: <list>   Change <$> = rate <$> + usage <$> + mix <$>   Place: <…>   First day: <…>
| Suspect | Fit | Test | Result |
Cause: <named>: CONFIRMED | CORRELATED, UNCONFIRMED | UNKNOWN   Still costs: <per month>
Fix: <action, owner>   Alert: <what to add>  → /cost-guardrails
```

A cause in code goes to `@cost-reviewer` with its `path:line`. End every run, stopped ones too, with one line:

```
UE-4 spend-anomaly-triage · checked (Δ <amount> <currency> = rate <…> + usage <…> + mix <…>; cause CONFIRMED | CORRELATED, UNCONFIRMED | UNKNOWN)
UE-4 spend-anomaly-triage · NOT-RUN (no billing export | no daily rows)
UE-4 spend-anomaly-triage · blocked (<which stop>)
```

A cause is a finding only after its test ran ([`refute-before-report.md`](../../../../snippets/refute-before-report.md), [`precedents/finops.md`](../../../../snippets/precedents/finops.md) § 4, § 7). The split's sum is V589 ([`proof-oracles.md`](../../../../snippets/proof-oracles.md) § FinOps).
