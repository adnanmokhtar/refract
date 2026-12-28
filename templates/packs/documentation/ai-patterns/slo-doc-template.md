---
name: slo-doc-template
description: "The page that records one SLO for stakeholders: statement, why this target, exclusions, owner, what stops when the budget is gone. Not the budget arithmetic or burn-rate alerts (observability's slo pattern, /add-slo)."
kind: ai-pattern
pack: documentation
---

# Pattern: SLO document template

The arithmetic, the alert tiers and SLO as code are in `ai/patterns/slo.md` (observability pack). Without that pack, write the document and mark the alert rules `UNSPECIFIED`: never invent them. Not for a service you cannot measure yet: measure first.

**It is not active without:**
- The statement: `<measure> <comparator> <target> over <rolling window>`.
- The query, cited at `path:line`.
- Two weeks of measured numbers behind the target, cited.
- One owner team, by name.
- A burn-rate alert, cited at `path:line` (at least the fast one).
- The runbook for a breach, by path.

## Choosing

- **The target:** the lowest that is commercially acceptable, one step below what you see today: one equal to today's best is broken every normal week. It cannot be higher than what the service depends on. Down per 30 days: 99% about 7 h 12 min, 99.5% 3 h 36 min, 99.9% 43 min, 99.95% 22 min, 99.99% 4 min (needs several regions).
- **The window:** rolling 30 days; 7 for a young product. A calendar month resets and invites a rush at its end.
- **What the budget is for:** write down what stops when it is gone.
- **Split by what matters:** an average hides one tenant or region at 95%.
- Start with one service, one measure, one alert, for a month.

## The document: `ai/runbooks/slo-<name>.md`

```markdown
# SLO: api.availability ≥ 99.9% over 30 days

**Owner:** Platform team
**Reviewed:** 2026-04-01 (every quarter)
**Status:** Active

## What is measured
Answers other than 5xx over all valid requests, at the load balancer. Query: `deploy/slo/api.yml:12`.

## Why this target
Pro customers have 99.9% in their contract. Measured 99.95% over the last two weeks: `<dashboard>`.

## Not counted
- Maintenance announced a day ahead · 4xx, the caller's error · `/internal`, no customer uses it.

## Alerts
- Fast burn: `deploy/alerts/api.yml:20`, pages platform on call. Slow burn: `:34`, a ticket.

## When the budget is gone
Feature releases stop until 25% is back. The owner decides exceptions.

## On a breach
`ai/runbooks/api-availability-breach.md`
```

Never alert on the SLO itself: it comes a month late. Alert on how fast the budget burns.
