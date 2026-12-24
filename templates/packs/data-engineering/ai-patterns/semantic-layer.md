---
name: semantic-layer
description: 'Pattern: Semantic Layer (one definition per metric, at one altitude, with its filters and denominator declared)'
kind: ai-pattern
pack: data-engineering
---

# Pattern: Semantic Layer

> **Hard rule:** Every business number has one definition in one place, with its filters, its denominator, its grain, its time rule and its owner. The same number computed again anywhere, the dashboard tool included, is a defect with a line on each side.

**Use it** when two dashboards disagree, a definition is about to change, or nobody can say which revenue is the real one. **Not** for one number with one reader, nor before the marts are stable.

**Settle first:** who owns the number (an engineer never picks which revenue is true) · per what: order, user or day · the denominator of every rate · the real difference over a real period; "basically the same" is not a result.

## What a definition holds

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

Without the denominator, the filters or the time rule it is a name, not a definition.

## Where it lives

| Place | Good when | Price |
|---|---|---|
| A metrics file that dashboards and warehouse both read | many readers, several tools, several grains | one more system |
| A column in one mart | few readers, one grain | another grain needs another model |
| The dashboard tool | never for a shared number | no review, no test, no trace |

## Adding up

- Rates keep two parts, so they are right at every grain.
- A count of distinct people does not add up from daily counts: compute it from the detail, or say it is an estimate and by how much.
- Balances take the end of the period, not the sum.

## Changing one

1. Compute old and new over a real period, and publish the difference.
2. Decide whether past numbers are restated. If not, the break has a date and readers are told.
3. New version, with what changed and why.
4. Move each reader `lineage-trace` names, then remove the old one.

## What to look for

- the same word in two marts with other filters → `collapse-duplicate-definition` (name the one that stays)
- a rate stored as one column → `split-ratio-columns`
- a dashboard formula on raw columns → `repoint-bi-to-metric`
- no owner → `assign-metric-owner`
- an exclusion with no reason, such as a list of ids → `document-metric-exclusion`
- two totals for one word that differ → `reconcile-dashboard-totals`
- a changed definition and no word on the past → `state-historical-series-effect`

**Closure verbs:** `collapse-duplicate-definition`, `split-ratio-columns`, `repoint-bi-to-metric`, `assign-metric-owner`, `document-metric-exclusion`, `reconcile-dashboard-totals`, `state-historical-series-effect`.

See also: [`dimensional-model`](dimensional-model.md), [`transformation-layers`](transformation-layers.md). Which numbers a business should have: `/suggest-metrics` (business pack).
