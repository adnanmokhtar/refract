---
description: "Use when asked who owns the cloud spend, or how much of the bill has no tag or team: keys missing in code, and coverage by money from a billing export. Proposes, never retags. Not for cost per customer (/cost-model)."
kind: command
pack: finops
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /audit-cost-attribution [--period <billing-period>] [--export=<FOCUS or CUR path>]

How much of the bill has an owner, **by money, not by number of resources**: the untagged 3 % is usually the cluster. Run it before `/cost-model`. Method: `ai/patterns/spend-allocation.md`.

## 1. Settle first

From `ai/finops/attribution.md` or a policy file; ask what is missing, as `askPolicy` says ([`ask-policy.md`](../../../snippets/ask-policy.md)): the required keys and their allowed values, each value's owner, whether accounts or tags carry ownership, the shared-cost basis, the period (whole months). **No policy: propose one from the pattern and stop.** No list of allowed values: correctness cannot be judged; say so.

## 2. Two halves

- **Code, always.** Run `allocation-scan` §1 to §4 with the policy: plans after defaults and modules, pod templates and namespaces in every environment, create lines in runbooks. A resource made from code with no key is a gap in the module, not in the resource.
- **Money, with `--export`.** `python3 -I .claude/skills/unit-cost-probe/scripts/bill-lane.py columns <export>`, then `attribution <export> --required-keys <keys> --allowed '<key>=<v1|v2>' --untaggable <file, one service or type a line>` (the quotes keep the shell from reading `|` as a pipe). Never pull the bill yourself. No export: `NOT-RUN (no billing export)`; do not put a resource count in its place.

Four categories, each with its own fix:

| Category | Fix |
|---|---|
| tagged, valid value, a team that exists | none |
| **mis-tagged**: a wrong or dead value (never counted as tagged) | the value list, enforced |
| **untagged**, could be tagged | required at creation, in the shared module |
| **untaggable**: tax, support, some network lines | a written rule to divide it |

Shared pool: its basis is computed from a named metric, or marked `ASSERTED`, or it is unallocated. Showback: does each owner get a number, and did anyone act on the last one?

## 3. Check

- The four add up to the bill, per currency (V589 in [`proof-oracles.md`](../../../snippets/proof-oracles.md) § FinOps).
- Take the largest tagged resources: is the owner a team that exists today?
- Try the proposed enforcement offline: the same walk refuses a plan, a render or a create line without the key (V575, V576, V577), and passes with it. Never by creating a resource.
- `@finops-analyst` reviews the numbers.

## 4. Output

```
## /audit-cost-attribution: <period>
Owned share of spend: <%>          (or: NOT-RUN (no billing export))
Category | Spend | % | Fix | Owner
By service, most untagged money first: Service | Untagged | % of it | Made from code? | Fix
Shared pool: <amount, %>, basis <…>, computed from <metric | ASSERTED>
Showback: <n> owners, <cadence>, <n> acted on the last report
In code: §1 <k of n carry every key> · §2 <drift> · §3 <templates, namespaces missing> · §4 <create lines>
<path:line> TG-n: <what is missing>, one line each
Proposal: <the module or default to change>, proof <V-number: fails → passes | not tried>
Status: COMPLETE | INCOMPLETE: <what is missing>
```

Write `ai/finops/attribution.md`: policy, coverage, untaggable list with its rule, shared basis, showback map. **Never retag:** it rewrites someone's cost history. COMPLETE needs the money half reconciled, a fix for every category and a tried proposal.

End with `## What to do next`: `/cost-guardrails --from-audit` for the TG findings, then `/cost-model`.
