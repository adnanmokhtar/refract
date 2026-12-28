---
name: semantic-layer
description: 'One definition per business number, with its filters, denominator, time rule and owner, and how to change one. For two dashboards that disagree or a metric about to change.'
kind: ai-pattern
pack: data-engineering
---

# Pattern: Semantic Layer

> **Hard rule:** Every business number has one definition in one place, with its filters, its denominator, its grain, its time rule and its owner. The same number computed again anywhere, the dashboard tool included, is a defect with a line on each side.

Not for one number with one reader, nor before the marts are stable. The owner picks which revenue is true, never an engineer, and sees the real difference over a real period: "basically the same" is not a result.

```yaml
metrics:
  - name: refund_rate
    owner: finance
    grain: day
    model: ref('fct_order_lines')
    numerator: sum(case when is_refunded then net_minor else 0 end)
    denominator: sum(net_minor)
    time: { column: paid_at, zone: tenant }
    filters:
      - { where: "not is_test_account", why: "internal shops" }
      - { where: "status <> 'cancelled'", why: "never charged" }
    version: 2
    changed: 2026-03-01, partial refunds now count; history restated
```

**Where it lives:** a metrics file that dashboards and warehouse both read (many readers, tools or grains), or a column in one mart (few readers, one grain). Never the dashboard tool for a shared number: no review, no test, no trace.

**Adding up:** as `dimensional-model` says. A count of distinct people does not add up from daily counts: compute it from the detail, or say it is an estimate and by how much.

**Changing one:** compute old and new over a real period and publish the difference · decide whether past numbers are restated, else the break has a date and readers are told · a new version with why · move each reader `lineage-trace` names, then remove the old one.

**Closure verbs:** `collapse-duplicate-definition` (name the one that stays) · `split-ratio-columns` · `repoint-bi-to-metric` · `assign-metric-owner` · `document-metric-exclusion` (a list of ids with no reason) · `reconcile-dashboard-totals` · `state-historical-series-effect`.

Which numbers a business should have: `/suggest-metrics` (business pack).
