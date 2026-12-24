---
name: commitment-strategy
description: 'Pattern: Commitment Strategy (coverage vs utilisation, the sustained floor, break-even, expiry as a decision)'
kind: ai-pattern
pack: finops
---

# Pattern: Commitment Strategy

> **Hard rule:** Commit at or below the lowest use that is always there, never at the average. Report coverage and utilisation together. Every purchase states when it pays off and how it loses. Every end date is a decision with an owner, because doing nothing raises the bill.

**Use it** before buying or renewing, each quarter, two months before an end date, and when a cost moved because the price did. **Not** with less than a full season of history, before a planned move inside the term, or for fixed-price capacity.

**Settle first:** hourly use over a season · what is already owned and when it ends · planned changes inside the term.

## Two numbers that pull apart

**Coverage:** the share of eligible use that gets the discount. **Utilisation:** the share of what was bought that is used. 100 % coverage at 60 % utilisation is worse than 70 % at 95 %. Give both per service: a total hides one fully covered service beside a bare one. List what no commitment can cover, so nobody chases it.

## The amount

```
hourly use over a full season        → low percentile (say p5)      = the floor
floor − workloads with an end date   = what is safe to commit
pays off after                       = term × (1 − discount)        # months of use needed
```

The average is above the floor by definition, so it wastes every night and weekend.

**Write the bet:** *saves X if use stays above Y for Z of N months; loses W if `<workload>` stops before month Z.* A discount percentage is not a decision.

## The kind

| Counted in | Moves across | Lost when | Discount |
|---|---|---|---|
| money per hour | sizes, families, often regions | you spend less altogether | low |
| vCPU, memory, nodes | sizes in a family | the family or region changes | middle |
| one exact shape | nothing | any resize | high |

Take the coarsest kind whose floor you trust: the smaller discount is the price of being able to change. Sure of level and shape: longer, more upfront. Sure of the level only: shorter or coarser. Not sure of the level: do not buy.

Spread an upfront payment over its term in every report, or the purchase month looks like an accident.

## The end date

Use is flat and the bill steps up: the most common surprise there is. Each end date is in `/cost-guardrails` with an owner, a notice well ahead and the rise already computed. Work out the floor again before renewing: automatic renewal buys last year's shape.

## What to look for

Code does not show these; `commitment-coverage` (UE-3) reads them from the export.

- one of the two numbers without the other
- bought at the average or above
- utilisation low for a whole period, in money
- an end date within 90 days with no owner and no computed rise
- a long term on a short-lived workload; a scope one resize will strand
- a saving against list price (`candidate-pricing` §2)
