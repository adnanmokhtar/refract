---
name: spend-allocation
description: 'How every part of a cloud bill gets an owner: tags required at creation, a written rule for what cannot be tagged, a basis for shared cost, and reports somebody acts on.'
kind: ai-pattern
pack: finops
---

# Pattern: Spend Allocation

> **Hard rule:** Ownership is measured by money, not by number of resources. A wrong tag counts as no tag. What cannot be tagged has its own written rule. Shared cost is divided by a declared, computed basis or it is unallocated. Tags are required when a resource is created, not hunted for afterwards.

Not for one team in one account: the account is the answer. "97 % of resources are tagged" says little: the other 3 % is usually the cluster.

## Four groups that add up to the bill

| Group | Means | Cure |
|---|---|---|
| tagged, valid | the value is in the list and names a team that exists | none |
| mis-tagged | a dead team, a typo, `production` for `prod` | enforce the value list |
| untagged | could be tagged, nobody did | require it at creation, in the shared module |
| untaggable | tax, support, some network and marketplace lines | a written rule to divide it |

## Require it at creation

```hcl
provider "aws" {
  region = var.region
  default_tags { tags = { team = var.team, env = var.env } }   # no default value: plan fails without them
}
```

Kubernetes: the policy's keys on the **pod template** and the namespace, through one `labels` transformer (`includeTemplates: true`, `includeSelectors: false`). By hand: the flag on every create line in the runbook.

**Few keys, strict values:** owner, product, environment, and cost centre when finance needs it.

## Shared cost

By requests, by CPU and memory, by seats or customers, or an even split: each is fine when written down, with the metric and the date it was chosen. Requests let batch users off lightly, CPU lets bursty users off, seats hide uneven use. Not computed from a metric: mark it `ASSERTED`.

## Showback, then chargeback

**Showback** tells each owner (a team or a role) their number, their unit cost and its trend, at the pace they decide, with an action. Two reports nobody acted on: the problem is ownership, not the report.

**Chargeback** moves money between budgets, so 15 % unallocated now needs a rule, and an `ASSERTED` basis will be disputed. Before switching: work both out again, name who settles a dispute, and say what happens to last quarter when a tag was wrong.

In code: `allocation-scan` §1 to §4. In money: `/audit-cost-attribution`.
