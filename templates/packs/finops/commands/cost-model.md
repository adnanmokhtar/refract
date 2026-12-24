---
description: "Use when asked what one customer, order or request costs to serve, before pricing or a budget: a cost tree from the billing export, each branch measured, allocated or not derivable. Not for a sudden jump (spend-anomaly-triage)."
kind: command
pack: finops
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /cost-model [<unit>] [--refresh] [--export=<FOCUS or CUR path>]

What one unit of the business costs, split into the branches that make it. The tree is the result; the total alone tells nobody what to do. Method: `ai/patterns/unit-economics.md`.

## 1. Settle first

Ask what the files do not say, once, as `askPolicy` says ([`ask-policy.md`](../../../snippets/ask-policy.md)):

- **The unit and how it is counted:** a sentence and a query. "Per user" is three counts: registered, active, paying.
- **The period:** whole billing months.
- **The shared-cost basis:** how a cluster or platform divides. A person decides it; never pick one because the sum works.
- **The price model:** on demand, committed, or fixed. Fixed capacity has no marginal cost: model shares of the pool and say so.

**No export: halt** with `NOT-RUN (no billing export)` and the columns it must hold. Never call a billing API. High share with no owner: run `/audit-cost-attribution` first and report the percentage.

## 2. Build

1. **Draw the tree** before touching data. Every branch names what is billed: requests, vCPU-seconds, GB-months, GB moved, operations, hours, tokens.
2. **Fill it** through `@finops-analyst` (not installed: yourself) and `bill-lane.py` (`.claude/skills/unit-cost-probe/scripts/`): `columns` first (the cost column read), `summary` per branch, `attribution` for the share with no owner, `split` for the change. A unit price is the bill line's cost ÷ quantity, or a provider page opened now (address, region, date, "list price"); never memory or a runbook.
3. **Label every branch:** `measured` · `ALLOCATED (basis: <named proxy>)` · `NOT DERIVABLE: <what would provide it>`. There is no fourth.
4. **Compare** with the last model: rate, usage or mix.
5. **Revenue per unit**, when known: margin = revenue − cost. Without it nobody can say whether the number is a problem.

## 3. Check

- Branches + unallocated = the bill, to the cent, per currency (V589 in [`proof-oracles.md`](../../../snippets/proof-oracles.md) § FinOps). A gap is found, not rounded away.
- The count agrees with a second source; if not, that is a finding.
- One branch run again with `unit-cost-probe` gives the same.
- `@cost-architect` agrees the tree matches the system. Not installed: put each billed part of the infrastructure code beside its branch, and mark the check `self-verified`.

## 4. Output

```
## /cost-model: <unit>, <period>
Unit: <unit> (counted by <query>)   Price model: <…>   Shared basis: <…>   No owner: <%>
Branch | Billed on | Usage/unit | Unit price (source, date) | Cost/unit | Share | Basis
Cost per unit <$> (measured % · allocated % · not derivable %), read as <low> to <high>
Revenue per unit <$>   Margin <$>   Change: rate <$> · usage <$> · mix <$>
Reconciliation: branches + unallocated = <$> against bill <$>: match | gap
Expected: <$/unit> ± <threshold>, owner <role>
Status: COMPLETE | INCOMPLETE: <what is missing>
```

COMPLETE: it reconciles, every branch has a label, the count has a source, the basis was declared, and `ai/finops/unit-economics.md` holds the tree, the expected cost and threshold, the not-derivable list (the instrumentation backlog), the date and the next refresh (each quarter, or when the system changes).

End with `## What to do next`: `/cost-guardrails` for the expected cost, then each not-derivable branch.
