---
name: commitment-coverage
description: "Reads a billing export before reserved instances, savings plans or committed use are bought or renewed, or when one is about to end: how much use is covered, how much is wasted, and how long it must run to pay off."
kind: skill
pack: finops
allowed-tools: [Read, Grep, Glob, Bash]
---

# commitment-coverage

A commitment is a bet on the lowest level of use. How to judge one: `ai/patterns/commitment-strategy.md`.

**Stop**, with the ledger line: less than one full season of hourly use · a move or rewrite planned inside the term and nobody said how it changes use (ask) · the terms on offer are not known · nobody can list what is already owned · the capacity has a fixed price.

## Steps

1. **What is owned, by expiry.** `python3 -I .claude/skills/unit-cost-probe/scripts/bill-lane.py` `columns <export>`, then `commitments <export> --period YYYY-MM --expiry <inventory> --as-of <date> --within-days 90`: coverage per currency and, per commitment, used and unused cost and what ends soon.
2. **Coverage** per service and scope, never only in total; list what no commitment can cover. **Utilisation** per commitment, with the waste in money.
3. **The floor**, a low percentile of **hourly** use over a full season, less the workloads with an end date. The script reads cost rows, so this needs the usage data.
4. **Say one:** buy (kind, scope, term, payment, amount) · hold · part (the floor only) · let it lapse (with the rise in the bill). With the bet: "Saves X if use stays above Y for Z months; loses W if `<workload>` stops before month N." Use the provider's own product name.

Watch for: a commitment bought last week judged by today's use; a discount the provider already gives across the organisation.

## Report

```
## commitment-coverage: <scope>, <date>
| Commitment | Product | Kind | Scope | Term | Value/h | Ends | Used % | Wasted |
| Service | Use that can be covered | Covered % | Cannot be covered |
Coverage <%>, utilisation <%>. Floor <value> (p<n>, <window>), lasting part <value>
Say: <buy | hold | part | let lapse>. The bet: <sentence>. Ends in 90 days: <rise in the bill>
```

Each end date goes to `/cost-guardrails` as a dated, owned notice. End every run, stopped ones too, with one line:

```
UE-3 commitment-coverage · checked (<n> commitments, coverage <%>, utilisation <%>, <k> expiring ≤ 90 d)
UE-3 commitment-coverage · NOT-RUN (no billing export | no commitment inventory)
UE-3 commitment-coverage · blocked (<which stop>)
UE-3 commitment-coverage · N/A (fixed-price capacity | no commitment for this use)
```

Sums are checked by V589 ([`proof-oracles.md`](../../../../snippets/proof-oracles.md) § FinOps). Cutting use under a paid commitment can raise the bill ([`precedents/finops.md`](../../../../snippets/precedents/finops.md) § 4).
