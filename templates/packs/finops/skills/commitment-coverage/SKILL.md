---
name: commitment-coverage
description: "Use before buying or renewing reserved instances, savings plans or committed use, or when one is about to expire. From a billing export: how much use is covered, how much is wasted, what expires, how long it must run to pay off."
kind: skill
pack: finops
allowed-tools: [Read, Grep, Glob, Bash]
---

# commitment-coverage

A commitment is a bet on the lowest level of use. Coverage (how much use gets the discount) and utilisation (how much of what was bought is used) pull against each other: always give both. Method: `ai/patterns/commitment-strategy.md`.

## Stop when

Print the ledger line and stop: less than one full season of hourly use · a move or rewrite is planned inside the term and nobody said how it changes use (ask) · the terms on offer are not known · nobody can list what is already owned · the capacity has a fixed price.

## Steps

1. **What is owned, by expiry.** `python3 -I .claude/skills/unit-cost-probe/scripts/bill-lane.py` `columns <export>`, then `commitments <export> --period YYYY-MM --expiry <inventory> --as-of <date> --within-days 90`. It prints coverage per currency and, per commitment, used and unused cost and what ends soon.
2. **Coverage** per service and scope, never only in total: one fully covered service hides a bare one. List what no commitment can cover.
3. **Utilisation** per commitment, with the waste in money.
4. **The floor.** A low percentile of **hourly** use over a full season, never the average; the script reads cost rows, so this needs the usage data. Take away workloads with an end date.
5. **The bet.** What share of the term must the use last to beat on demand? "Saves X if use stays above Y for Z months; loses W if `<workload>` stops before month N."
6. **Which kind.** Money per hour moves across sizes, families and often regions; a resource amount moves within a family; one exact shape moves nowhere and discounts most. **Take the coarsest kind whose floor you trust.** Use the provider's own product name.
7. **Say one:** buy (kind, scope, term, payment, amount) · hold · part (the floor only) · let it lapse (with the rise in the bill).

Watch for: a commitment bought last week judged by today's use; a discount the provider already gives across the organisation; a long term on a short-lived workload; a saving against list price; renewal without a new floor.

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
