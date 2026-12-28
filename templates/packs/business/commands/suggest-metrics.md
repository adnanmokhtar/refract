---
description: "Recommends the few numbers a dashboard should show, each tied to a decision, a formula and a source. --funnel=<flow> finds where people drop out of one flow, and one fix."
kind: command
pack: business
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# /suggest-metrics [<scope>] [--funnel=<flow>]

A dashboard tends to show what is easy to count. For each decision this product's people make again and again, is there a number that informs it? Say which are missing and how to compute them; build nothing. `<scope>` narrows it ("the owner's dashboard").

**A metric is recommended only if it passes all three:**
1. **A decision:** who does what differently because of it. None: it is vanity, named and skipped.
2. **Computable:** from data that exists (name the table, event or endpoint), or with the exact event or column to add.
3. **New:** not already shown. A count shown where the rate is the signal is an upgrade, not a new metric.

## The dashboard

1. **Read** `ai/business-domain.md` and `~/.claude/templates/business-domains/<domain>/` (unclear: ask once, never guess; its `feature-checklist.md` § Reports is the least to cover, not the whole), and `ai/users-and-personas.md` for who decides what (missing: print `Not validated: personas, decisions inferred`).
2. **List what is shown**, from the screens and the queries behind them: `metric | count, rate, money or trend | source`.
3. **Compare** across six groups: acquisition (where to spend), conversion (where people drop), revenue (is money healthy, net of refunds), retention (growing or leaking), operations (what is breaking), product (what to expand or cut).
4. **Rank** by how much it changes this week's work, then by how easy it is to compute. Each is `recommend-metric`, `upgrade-count-to-rate`, `pair-metric` (misleading alone: conversion needs its traffic source), `flag-vanity` or `name-missing-instrumentation`. Three blocked on one missing event: recommend that event first. All covered: say so, invent nothing.
5. **Write** `ai/analytics/metric-recommendations.md`, dated, added below earlier runs.

```
/suggest-metrics: <domain> · <surface>
Coverage: <C>/6 · <N> gaps · <V> vanity flagged
Already shown: <list>
Recommended:
  [Conversion] unfinished-booking RATE   upgrade-count-to-rate   HIGH   have-data
      decision: fix the form when it climbs
      formula: abandoned / started · source: bookings (status)
  [Acquisition] revenue by channel       recommend-metric        HIGH   needs-instrumentation: referrer on the session
Vanity skipped: <metric, why>
Not validated: <domain | personas | none>
```

End with `## What to do next`, best first, one line to paste per metric: `/add-feature "<metric> tile on the dashboard"`; when data is missing, `/add-telemetry` for the event first.

## `--funnel=<flow>`: one flow, one fix

1. **Define it:** a clear start and end, and for each step the event that fires on completion, at its `file:line`. A step with no event is the first finding. With the product pack, read `tracking-plan-scan`'s rows for these events.
2. **Read the numbers:** people per step, conversion and time, over a stated 30 days, from the project's analytics tool by a query the person runs or allows. No access: stop at the definition and the missing events. Never estimate a drop.
3. **Walk each step's failures** (`check-business-coverage` §6 rows if they exist).
4. **Recommend ONE fix:** the largest drop with a cause you looked into. Its gain is **observed** (it ran here: which test, when, for whom), **bounded** (the arithmetic ceiling, with its numbers) or **unquantified** (what would settle it). Never a forecast ("34% → 55%").

**Halt:** live for under 14 days; no data per step; drop-off mixed up with churn; more than one fix. Write `ai/audits/funnel-<flow>-<date>.md`: the steps and their events, the 30-day table, causes, the one fix, missing events.
