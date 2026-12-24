---
name: slo
description: 'Pattern: SLOs + Error Budgets + Burn-Rate Alerting'
kind: ai-pattern
pack: observability
---

# Pattern: SLOs + Error Budgets + Burn-Rate Alerting

> **Hard rule:** every service with users has at least one SLO on something they feel, an error budget (`1 − SLO`), and burn alerts on a long **and** a short window together: a fast page, a medium page and a slow ticket. CPU, pool use and queue depth are not SLIs.

**Use it** for a steady flow of requests or data that someone depends on. **Not** for a batch job ("did it finish?" plus an absence alert) or a prototype with no users.

This file is the method. The targets themselves live in `ai/runtime/slos.md`, written by `slo-audit`.

## Choose the SLI: good events ÷ valid events

| SLI | A good event | Fits |
|---|---|---|
| Availability | not a server error | any request service |
| Latency | answered faster than T | a path a person waits on |
| Correctness | complete and right | pipelines, billing, search |
| Freshness | data younger than the limit | caches, replicas, feeds |

- Latency is a **count** ("99% under 300 ms"), not a percentile: only a count adds up to a budget. T must be a bucket edge (`metrics.md`).
- Little traffic: count good minutes instead of good requests, or one failure eats the month.
- Say what is excluded from "valid" (health checks, the client's own errors) and why.
- Take the lowest target users accept, and keep it stricter than any contract: contract 99.9%, SLO 99.95%.

## The budget over 30 days

99% = 7.2 hours · 99.9% = 43 minutes · 99.95% = 21.6 minutes · 99.99% = 4.3 minutes. Spent: reliability work first until it recovers, and someone named decides that.

## The alerts

| Tier | Budget spent | Long window | Short window | Burn rate |
|---|---|---|---|---|
| **Page**, fast | 2% | 1h | 5m | 14.4 |
| **Page**, medium | 5% | 6h | 30m | 6 |
| **Ticket**, slow | 10% | 3d | 6h | 1 |

- It fires when **both** windows are above `(1 − SLO) × burn rate`. The long one ignores a blip; the short one stops the alert soon after recovery. Short = 1/12 of long.
- 6h at 6 is a page: it is an outage going on now. The 3d ticket is the only one that sees a slow leak; without it the month is missed in silence.
- **The arithmetic is the test, not the number:** `factor = budget_fraction × period / long_window` (`THR-OBS-BURN`). 30 days: `0.02 × 720 / 1 = 14.4`. 28 days: 13.44. 7 days: 3.36. Correct as well: a fourth ticket at 3 over 24h/2h
  (sloth), Pyrra's 14 / 7 / 2 / 1. A factor copied from another objective or another period is wrong. `burn-check.py` (`slo-rule-scan` §2) does the sum.

```yaml
- alert: CheckoutBudgetFastBurn
  expr: |
    job:slo_errors:ratio_rate1h{service="checkout"} > (14.4 * 0.001)
    and
    job:slo_errors:ratio_rate5m{service="checkout"} > (14.4 * 0.001)
  labels: { severity: page }
```

## SLO as code

Write a short spec beside the service and let a tool write the rules: Sloth or Pyrra on Prometheus, OpenSLO as a neutral format. Rules typed by hand drift. The registry links the spec.

Source: `sre.google/workbook/alerting-on-slos` (Table 5-8).
