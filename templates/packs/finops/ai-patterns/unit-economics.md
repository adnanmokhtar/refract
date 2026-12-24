---
name: unit-economics
description: 'Pattern: Unit Economics (driver tree, labelled branches, contribution margin, the error bar)'
kind: ai-pattern
pack: finops
---

# Pattern: Unit Economics

> **Hard rule:** Cost is a tree from one business unit down to what is billed, never one total. Every branch is `measured`, `ALLOCATED (basis: <named proxy>)` or `NOT DERIVABLE: <what would provide it>`. The tree adds up to the bill, and the share with no owner is shown as its error bar.

**Use it** when nobody can say what a customer or an order costs, before pricing or plan limits, before a budget or an alert. **Not** when the bill is smaller than the work of modelling it. Fixed-price capacity has no cost per extra unit: model shares of the pool and say so.

**Settle first:** how the unit is counted · how shared cost divides (a person decides) · an export with one row per charge.

## The tree

```
cost per <order>
├── api compute  = vCPU-s per order × price           measured
├── messages     = 1.4 per order × price per message  measured
├── shared       = cluster × share of requests        ALLOCATED (basis: request share)
└── search       = ?                                  NOT DERIVABLE: needs queries per customer
```

Every branch names what is billed: requests, vCPU-seconds, GB-months, GB moved, operations, hours, tokens. A branch measured on another axis ranks the options backwards. The largest branch says where to work; one of half a percent says where not to.

- **The count is half the model.** "Per user" is three numbers: registered, active, paying. Write a sentence and a query, and compare with a second source. A new rule for "active" moves the cost while nothing real changed.
- **The error bar.** With 30 % of the bill unowned, `$0.043` is a range. Measure ownership first (`spend-allocation.md`).
- **It adds up.** Branches + unallocated = the bill, per currency, every time.
- **Margin.** Revenue per unit − cost per unit. $12 a customer is an emergency on a $9 plan and noise on a $400 one. Look at groups of customers too: an average hides the few who lose money.
- **When it moves:** rate (new price, a purchase question), usage (more of it, engineering), mix (a dearer resource for the same need, usually an accident).

## What to look for

`unit-cost-probe` (UE-2) and `/cost-model` read these from the export; without one they say `NOT-RUN`.

- a cost per unit with no definition of the unit
- branches that add up to less than the bill, and nobody says so
- a number with no label, or a proxy nobody remembers choosing
- a cost that moved while use did not: check tags before believing it
- a model built once and never refreshed; no revenue beside it; one average for very different customers
- a price quoted in a doc with no date (`candidate-pricing` §4)
