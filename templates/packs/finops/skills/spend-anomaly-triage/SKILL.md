---
name: spend-anomaly-triage
description: "Use when the cloud bill jumped or keeps creeping up and nobody knows why. Splits the change into price, amount and mix, finds the first day, then tests each suspect (deploy, flag, job, expired discount). Needs a daily billing export."
kind: skill
pack: finops
allowed-tools: [Read, Grep, Glob, Bash]
---

# spend-anomaly-triage

"Service X went up" is where it happened, not why. The cause is nearly always something someone did on one day. Each suspect needs a cheap test that settles it.

## Stop when

Print the ledger line and stop: there is no daily export · it is a billing effect (step 1). With no deploy or flag history, go on but name no cause. If nobody ever stated what was expected, call it a discovery, not an anomaly.

## Steps

1. **Rule out the bill itself:** an upfront purchase, a support fee, a credit that ended, a refund, a month boundary, tax, currency, a price change at the provider.
2. **Split the change.** `python3 -I .claude/skills/unit-cost-probe/scripts/bill-lane.py` `columns <export>`, then `split <export> --base YYYY-MM --cur YYYY-MM --by sku`. **Rate:** same use, new price (→ `commitment-coverage`). **Usage:** more of the same. **Mix:** the same need on a dearer SKU, often by accident, and invisible in a service total. The parts add up to the change; a large unexplained part is itself the finding.
3. **Find the place:** account → service → **usage type** → region → tag. Then the **first day** (or hour) at the new level. A slow creep: fit the slope and find the day it changed. Compare like weekdays.
4. **Suspects**, ranked by how exactly the time fits, not by how likely the story sounds:

| Suspect | Test |
|---|---|
| deploy | starts inside its window; a revert brings it back |
| feature flag | cost follows the rollout percentage |
| traffic | requests moved by the same share |
| scheduled job, backfill | spend only on run days |
| retention change | a steady climb, not a step |
| commitment ended | the end date is the step |
| provider price | unit price moved, use did not |
| incident | retries or failover made the use |
| new environment | resources created that day |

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
