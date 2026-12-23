---
name: slo-doc-template
description: "Pattern: the SLO DOCUMENT template: how an SLO is written down (statement, why-this-target, exclusions, owner, breach runbook). Complements observability/slo.md, which owns the error-budget arithmetic and burn-rate alerting."
kind: ai-pattern
pack: documentation
---

# Pattern: SLO document template

How a reliability target is written down: the page a stakeholder reads. The arithmetic, the alert tiers and SLO as code are in `ai/patterns/slo.md` (observability pack). Without that pack, write the document and mark the alert rules `UNSPECIFIED`: never invent them.

**Write one when** the service has real users and someone on call, and the measure is a query you can run today. **Not for** a prototype, a staging environment, or a service you cannot measure yet: measure first.

**It is not active without:**
- The statement: `<measure> <comparator> <target> over <rolling window>`.
- The query, cited at `path:line`.
- Two weeks of measured numbers behind the target, cited.
- One owner team, by name.
- A burn-rate alert, cited at `path:line` (at least the fast one).
- The runbook for a breach, by path.

## Choosing

- **What to measure:** availability (good requests over all valid ones), latency (share of requests under a limit), freshness, correctness. Something the user feels, from real telemetry.
- **The target:** the lowest that is commercially acceptable, one step below what you see today. A target equal to today's best is broken every normal week. It cannot be higher than what the service depends on.

  | Target | Down per 30 days | Usual for |
  |---|---|---|
  | 99% | about 7 h 12 min | internal tools |
  | 99.5% | about 3 h 36 min | early products |
  | 99.9% | about 43 min | most SaaS APIs |
  | 99.95% | about 22 min | payment, login |
  | 99.99% | about 4 min | needs several regions |

- **The window:** rolling 30 days; 7 for a young product. A calendar month resets and invites a rush at its end.
- **What the budget is for:** what is left is there to spend on risky deploys, experiments and drills. Write down what stops when it is gone (new features wait until it recovers).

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

## Mistakes

- A number nobody tracks, so nothing changes when it is missed.
- An average that hides one tenant or region at 95%: split by what matters.
- "The team" as owner.
- An alert on the SLO itself: it comes a month late. Alert on how fast the budget burns.
- Starting everywhere. Take the one service users feel most, one measure, one alert, live with it a month, then add.
