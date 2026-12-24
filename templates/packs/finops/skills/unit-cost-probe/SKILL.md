---
name: unit-cost-probe
description: "Use when asked what one order, customer or request really costs, or to check a cost figure someone quoted. Works from a billing export; each part is measured, allocated or not derivable. Not for the whole model (/cost-model)."
kind: skill
pack: finops
allowed-tools: [Read, Grep, Glob, Bash]
---

# unit-cost-probe

A cost per unit is a division, and both sides mislead: spend with no owner on top, "per user" below. State where each side comes from, or give no figure.

## Stop when

Print the ledger line and stop:

- the unit is not defined: "monthly active users by `<query>`, same month" is a unit, "per user" is not
- the two sides cover different periods
- there is no export with one row per charge
- shared cost is in it and nobody chose how to divide it (a person decides)
- the capacity has a fixed price: give the share of the pool, there is no cost per extra unit

## Steps

1. **The count.** A sentence and a query: trials, internal accounts, customers who left? Compare with a second source; if they differ, that is the finding.
2. **The cost.** `python3 -I .claude/skills/unit-cost-probe/scripts/bill-lane.py` `--self-test`, then `columns <export>` (the cost column; `EffectiveCost` unless told, and it stops when absent), then `summary <export> --by service|sku|resource|tag:<key> --period YYYY-MM`. Whole months; commitments spread over their term; discounts in; one-off charges apart; never list price. Keep the filters and the row count.
3. **Divide branch by branch**, each labelled `measured`, `ALLOCATED (basis: <proxy>)` or `NOT DERIVABLE: <what would provide it>`.
4. **The error bar** is the share of spend with no owner (`attribution`): give a range, not a point.
5. **Three months at least**, per day when months differ in length. Split a change with `split`: rate, usage, mix.

Watch for: a new rule for "active" that moves the figure while nothing real changed; a month still open at the provider; many new customers who count fully and use little; a tag that exists and is wrong.

The same script serves `commitment-coverage` (`commitments`), `spend-anomaly-triage` (`split`), `/audit-cost-attribution` (`attribution`) and `candidate-pricing` §2. Exports from CUR 2.0 or Google Cloud take `--profile cur2|gcp`, others `--map`; read the `columns` output before trusting a figure ([`precedents/finops.md`](../../../../snippets/precedents/finops.md) § 30).

## Report

```
## unit-cost-probe: <unit>, <periods>
Count: <sentence>, source <query>, second source <agrees % | none>
Cost: <column>, filters <list>, <n> rows    No owner: <%>
| Branch | Cost | Cost/unit | Before | Change (rate, usage, mix) | Basis |
Total <$>/unit, read as <low> to <high>. Not derivable: <each, with what would provide it>
```

End every run, stopped ones too, with one line:

```
UE-2 unit-cost-probe · checked (<unit>, <periods>, error bar <%>, column <name>)
UE-2 unit-cost-probe · NOT-RUN (no billing export | unit not defined | export not row-level)
UE-2 unit-cost-probe · blocked (periods differ | shared basis not declared)
UE-2 unit-cost-probe · contention (fixed price: share of <pool>)
```

A unit cost is a measurement. It becomes a finding only against `ai/finops/unit-economics.md` (V589 in [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § FinOps).

`scripts/cost-lib.sh` is the shared start of the five finops detectors; keep this skill installed beside them.
