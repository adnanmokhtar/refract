---
description: "Finds what to cut from a live cloud bill: idle, oversized or forgotten resources, each by id, with its arithmetic, under its bill line. Monthly, or after a cost jump. Not a change under review (/cost-review) or a design (@cost-architect)."
kind: command
pack: infrastructure
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /cost-audit

Read-only. A finding is a resource id (or IaC `file:line`), its use, and `$N/mo` with the sum shown. "Looks too big" is not one. A live read uses only the profile the user confirms in this session.

## Three claims, three sources

| The row says | Only this settles it |
|---|---|
| it cost $N | the **per-resource billing export** (AWS CUR, Google detailed usage export, Azure cost and usage details). The console totals by service and cannot name a volume |
| it is too big | a **recommender** that read real use over a stated window, by its id. Never the instance type |
| nobody needs it | the **live inventory minus what the IaC declares**. A $3 address is invisible in the bill |

Where a recommender and the export disagree, the export wins: it holds what was really paid. Several clouds: compare in FOCUS. Kubernetes: the bill stops at the node, so without OpenCost or similar report "attribution unavailable", never a split by guess.

**From the files**, take `iac-cost-scan`'s rows (quantity × unit, no price); do not search again. **With finops installed**, `candidate-pricing` prices them, `@finops-analyst` reads the bill and `@cost-reviewer` checks. Without it, price them here under the halts below.

Classes: compute, storage (snapshots with no parent), database, network (NAT that a free endpoint replaces, cache hit rate), forgotten (addresses, balancers with no traffic, stopped machines, projects), commitments (used, over-bought), tags, jumps in the last 30 days.

## Halts before writing

1. Every row has a `$` figure and lists its resources by id; more than three go to an appendix. No "several", "roughly", "etc."
2. **The arithmetic is shown:** `<quantity> × <unit price>`, with the bill line, or the provider's price page for that region and its date. A price from memory is invented. Each total is the sum of its rows.
3. **A saving is never more than the resource costs today.** A cheaper tier saves the difference, not the line.
4. **The direction is stated.** Longer retention costs **more**. A commitment saves only on the steady part it covers.
5. Refuted first ([`refute-before-report.md`](../../../snippets/refute-before-report.md)): a standby that looks idle, a manual backup with no tag, a retention duty, the time a cold restore takes.
6. No owner found: `unowned: <id>` for a person, not a deletion. Under 20% memory margin in production: "needs canary".

## Report

Write `ai/audits/cost-<date>.md`:

```
## Cloud cost audit: <period>, <accounts>
Total $<X> (three months: <trend>) · top 5 services
Quick (under an hour)   <resources>  $<n>/mo = <quantity × unit, source>  now $<n>/mo  effort  check
Medium (days)           …
Structural              … per year
Forgotten: <list> · Commitments: <used, over-bought> · Untagged: <n> · Jumps: <date, cause>
Totals: quick $<n>/mo · medium $<n>/mo · structural $<n>/yr
```

End with `## What to do next`, by **savings**: BIGGEST SAVINGS, SMALLER, MARGINAL, each with the resource, the change, and the check that nothing breaks ([`review-action-plan.md`](../../../snippets/review-action-plan.md)): ask the owner before a delete, a canary before a smaller production machine. Then `/cost-audit` again on the next bill, which shows whether the saving came. Nothing left: "0 findings: spend baseline tight".
