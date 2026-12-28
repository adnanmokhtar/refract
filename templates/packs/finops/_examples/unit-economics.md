---
name: unit-economics
description: 'What one customer, order or request costs, as a tree from the business unit down to what is billed, with each branch labelled and the error stated. For pricing, plan limits or a budget.'
kind: example
pack: finops
---
<!-- generated-from: templates/packs/finops/ai-patterns/unit-economics.md
     Do not hand-edit: edit the source, then validate-pack-consistency.sh --recopy-apply. -->

# Pattern: Unit Economics

> **Hard rule:** Cost is a tree from one business unit down to what is billed, never one total. Every branch is `measured`, `ALLOCATED (basis: <named proxy>)` or `NOT DERIVABLE: <what would provide it>`. The tree adds up to the bill, and the share with no owner is shown as its error bar.

Not when the bill is smaller than the work of modelling it. Fixed-price capacity has no cost per extra unit: model shares of the pool and say so.

## The tree

```
cost per <order>
├── api compute  = vCPU-s per order × price           measured
├── messages     = 1.4 per order × price per message  measured
├── shared       = cluster × share of requests        ALLOCATED (basis: request share)
└── search       = ?                                  NOT DERIVABLE: needs queries per customer
```

A branch measured on another axis than what is billed ranks the options backwards. The largest branch says where to work; one of half a percent says where not to.

- **The count is half the model.** "Per user" is three numbers: registered, active, paying. Write a sentence and a query, and compare with a second source. A new rule for "active" moves the cost while nothing real changed.
- **The error bar.** With 30 % of the bill unowned, `$0.043` is a range. Measure ownership first (`spend-allocation.md`).
- **It adds up.** Branches + unallocated = the bill, per currency, every time.
- **Margin.** Revenue per unit − cost per unit. $12 a customer is an emergency on a $9 plan and noise on a $400 one. An average hides the few customers who lose money.
- **When it moves:** rate (new price, a purchase question), usage (more of it, engineering), mix (a dearer resource for the same need, usually an accident). A cost that moved while use did not: check tags before believing it.

Read from the export by `unit-cost-probe` (UE-2) and `/cost-model`.
