---
description: "Recommend the decision-driving KPIs a dashboard should show, cited and prioritized; --funnel=<flow> audits one funnel's drop-off."
kind: command
pack: business
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# /suggest-metrics [<scope>] [--funnel=<flow>]

A dashboard tends to show what is easy to count, not what helps someone decide. For each decision the product's people make again and again, is there a number that informs it? This command says which metrics are missing and how to compute them; it builds nothing. Is one feature complete: `/audit-business`. `<scope>` narrows it ("the owner's dashboard").

**A metric is recommended only if it passes all three:**
1. **A decision:** who does what differently because of it. None: it is vanity, named and skipped (if the person wants it anyway, label it so).
2. **Computable:** from data that exists (name the table, event or endpoint), or with the exact event or column to add.
3. **New:** not already shown. A count shown where the rate is the signal is an upgrade, not a new metric.

## The dashboard

1. **Read** `ai/business-domain.md` and `~/.claude/templates/business-domains/<domain>/` (domain unclear: ask once, never guess), and `ai/users-and-personas.md` for who decides what (missing: go on, and print `Not validated: personas, decisions inferred`).
2. **List what is shown**, from the screens and the queries behind them: `metric | count, rate, money or trend | source`.
3. **Compare** with six groups. The domain's `feature-checklist.md` § Reports is the least to cover, not the whole.

| Group | Decision | For example (a shop) |
|---|---|---|
| Acquisition | where to spend | visits and revenue by channel, new visitors, cost per customer |
| Conversion | where people drop | conversion rate, drop per checkout step, cart-abandonment rate, revenue per visitor |
| Revenue | is money healthy | sales, average order, margin, discounts, net of refunds |
| Retention | growing or leaking | repeat rate, new against returning, lifetime value, cohorts |
| Operations | what is breaking | refund rate, delivery time, failed payments, out of stock, complaints |
| Product | what to restock or cut | best and worst sellers, turnover, low stock, margin by product |

4. **Rank** by how much it changes this week's work, then by how easy it is to compute. Low value: optional, no padding. Each is one of: `recommend-metric`, `upgrade-count-to-rate`, `pair-metric` (misleading alone: conversion needs its traffic source), `flag-vanity`, `name-missing-instrumentation`.
5. **Write** `ai/analytics/metric-recommendations.md`, dated, added below earlier runs. Drop any without a decision, a formula and a source. All covered: say so, invent nothing. Three blocked on one missing event: recommend that event first.

```
/suggest-metrics: <domain> · <surface>
Coverage: <C>/6 · <N> gaps · <V> vanity flagged
Already shown: <list>
Recommended:
  [Conversion] cart-abandonment RATE   upgrade-count-to-rate   HIGH   have-data
      decision: fix checkout when it climbs
      formula: abandoned_carts / carts_created · source: carts (status)
  [Acquisition] revenue by channel     recommend-metric        HIGH   needs-instrumentation: referrer on the session
Vanity skipped: <metric, why>
Not validated: <domain | personas | none>
```

End with `## What to do next`, best first, one line to paste per metric: `/add-feature "<metric> tile on the dashboard"`; when data is missing, `/add-telemetry` for the event first.

## `--funnel=<flow>`: one flow, one fix

1. **Define it.** A clear start and end (cart → address → payment → confirmed). For each step, the event that fires on completion, at its `file:line`. A step with no event is the first finding. With the product pack, read `tracking-plan-scan`'s rows for these events.
2. **Read the numbers:** people per step, conversion and time, over a stated 30 days, from the project's analytics tool by a query the person runs or allows. No access: stop at the definition and the missing events. Never estimate a drop.
3. **Walk each step's failures:** the call fails, wrong input, refused (card, limit, permission), the tab closed. Use `check-business-coverage` §6 rows if they exist.
4. **Recommend ONE fix:** the largest drop with a cause you looked into. Its gain is **observed** (it ran here: which test, when, for whom), **bounded** (the arithmetic ceiling, with its numbers) or **unquantified** (what would settle it). Never a forecast ("34% → 55%").

**Halt:** live for under 14 days; no data per step; drop-off mixed up with churn; more than one fix. Write `ai/audits/funnel-<flow>-<date>.md`: the steps and their events, the 30-day table, causes, the one fix, missing events, and duties and recoveries seen on the way.
