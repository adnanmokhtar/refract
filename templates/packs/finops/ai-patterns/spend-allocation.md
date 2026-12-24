---
name: spend-allocation
description: 'Pattern: Spend Allocation (tagging taxonomy, shared-cost basis, untaggable spend, showback that someone acts on)'
kind: ai-pattern
pack: finops
---

# Pattern: Spend Allocation

> **Hard rule:** Ownership is measured by money, not by number of resources. A wrong tag counts as no tag. What cannot be tagged has its own written rule. Shared cost is divided by a declared, computed basis or it is unallocated. Tags are required when a resource is created, not hunted for afterwards.

**Use it** before a unit cost model, when a team says "that is not ours", after a migration or a reorganisation. **Not** for one team in one account: the account is the answer.

**Settle first:** the required keys · the allowed values and who owns each · the basis for shared cost.

## Four groups that add up to the bill

| Group | Means | Cure |
|---|---|---|
| tagged, valid | the value is in the list and names a team that exists | none |
| mis-tagged | a dead team, a typo, `production` for `prod` | enforce the value list |
| untagged | could be tagged, nobody did | require it at creation |
| untaggable | tax, support, some network and marketplace lines | a written rule to divide it |

"97 % of resources are tagged" says little: the other 3 % is usually the cluster.

## Require it at creation

```hcl
provider "aws" {
  region = var.region
  default_tags { tags = { team = var.team, env = var.env } }   # no default value: plan fails without them
}
```

Kubernetes: the policy's keys on the **pod template** and the namespace, through one `labels` transformer (`includeTemplates: true`, `includeSelectors: false`). By hand: the flag on every create line in the runbook. A programme that only looks for untagged resources finds the same ones every month.

**Few keys, strict values:** owner, product, environment, and cost centre when finance needs it.

## Shared cost

| Basis | Fits | Unfair to or for |
|---|---|---|
| share of requests | request-driven platforms | batch users pay too little |
| share of CPU, memory, storage | shared clusters | bursty users pay too little |
| seats or customers | per-customer platforms | use per seat differs widely |
| even split | small teams | everyone, once it grows |

Each is fine when written down, with the metric and the date it was chosen. Not computed from a metric: mark it `ASSERTED`.

## Showback, then chargeback

**Showback** tells each owner (a team or a role) their number, their unit cost and its trend, at the pace they decide, with an action. Two reports nobody acted on: the problem is ownership, not the report.

**Chargeback** moves money between budgets, so 15 % unallocated now needs a rule, and an `ASSERTED` basis will be disputed. Before switching: work both out again, name who settles a dispute, and say what happens to last quarter when a tag was wrong.

## What to look for

In code: `allocation-scan` §1 to §4. In money: `/audit-cost-attribution`.

- ownership given in resources with no money figure
- resources made from code with no tag: the gap is in the module
- values outside the list or naming a team that is gone; two spellings of one key
- a shared pool with no basis, or `ASSERTED` under a chargeback
- untaggable spend shrugged off at a tenth of the bill
- showback with no action for two rounds
