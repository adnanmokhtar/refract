---
name: commitment-strategy
description: 'How much reserved or committed capacity to buy, of which kind, and what to do when it ends. For a purchase, a renewal, or a cost that moved because the price did.'
kind: ai-pattern
pack: finops
---

# Pattern: Commitment Strategy

> **Hard rule:** Commit at or below the lowest use that is always there, never at the average. Report coverage and utilisation together. Every purchase states when it pays off and how it loses. Every end date is a decision with an owner, because doing nothing raises the bill.

Not with less than a full season of history, before a planned move inside the term, or for fixed-price capacity.

**Coverage** is the share of eligible use that gets the discount, **utilisation** the share of what was bought that is used; they pull apart. 100 % coverage at 60 % utilisation is worse than 70 % at 95 %. Give both per service: a total hides one fully covered service beside a bare one.

## The amount

```
hourly use over a full season        → low percentile (say p5)      = the floor
floor − workloads with an end date   = what is safe to commit
pays off after                       = term × (1 − discount)        # months of use needed
```

**Write the bet:** *saves X if use stays above Y for Z of N months; loses W if `<workload>` stops before month Z.* A discount percentage is not a decision.

## The kind

| Counted in | Moves across | Lost when | Discount |
|---|---|---|---|
| money per hour | sizes, families, often regions | you spend less altogether | low |
| vCPU, memory, nodes | sizes in a family | the family or region changes | middle |
| one exact shape | nothing | any resize | high |

Take the coarsest kind whose floor you trust: the smaller discount is the price of being able to change. Sure of the level only: shorter or coarser. Not sure of the level: do not buy. Spread an upfront payment over its term in every report, or the purchase month looks like an accident.

## The end date

Use is flat and the bill steps up: the most common surprise there is. Each end date is in `/cost-guardrails` with an owner, a notice well ahead and the rise already computed. Work out the floor again before renewing: automatic renewal buys last year's shape.

Read from the export by `commitment-coverage` (UE-3).
