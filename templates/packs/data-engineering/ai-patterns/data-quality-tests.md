---
name: data-quality-tests
description: 'Pattern: Data Quality Tests (four floors: structural, temporal, distributional, reconciliation; severity and routing)'
kind: ai-pattern
pack: data-engineering
---

# Pattern: Data Quality Tests

> **Hard rule:** Every table people read clears four floors: its shape is right, it is there and fresh, it is plausible, and it agrees with its source. Every test has a severity, an owner and a place its failure goes. A money table that is never compared with its source is not covered, however many column tests it has.

**Use it** for any table behind a decision, a payment, a report or an export, and after a wrong number reached someone. **Not** for scratch models with an end date, nor raw landing tables: test the staging model above them.

**Settle first:** the grain · how late is late · what a failure does (stop, set aside, warn) · who owns it. Each limit comes from the table's own history or a stated business bound, never "5% is standard".

## The four floors

```yaml
models:
  - name: fct_shipments
    data_tests:
      - dbt_utils.unique_combination_of_columns:          # shape: the whole key
          arguments: { combination_of_columns: [shipment_id, line_no] }
      - dbt_expectations.expect_table_row_count_to_be_between:   # time: not empty
          arguments: { min_value: 1 }
      - totals_match_source:                              # agreement: fails, not logs
          arguments: { source: ref('stg_shipments'), measure: net_minor, by: shipped_on }
    columns:
      - name: line_no
        data_tests: [not_null]
      - name: status
        data_tests:
          - accepted_values: { arguments: { values: [packed, sent, returned] } }   # as the CASE
      - name: weight_g
        data_tests:
          - dbt_expectations.expect_column_mean_to_be_between:   # likelihood: drift
              arguments: { min_value: 200, max_value: 900 }      # last 90 days
              config: { severity: warn }
```

1. **Shape.** The key as a whole, never column by column. Join columns not NULL. Links to each dimension. Values the same as each `CASE`. Amounts within bounds.
2. **Time.** Freshness close to the load's rhythm (a seven-day limit on a daily table is decoration). Rows within a band from history: a load of zero rows passes every column test. History: one current row, no overlap, no gap.
3. **Likelihood.** NULL share, mix of categories, mean and total against the last period. It catches cents turned to dollars on the day.
4. **Agreement.** Rows and sums against the source, daily totals against the detail. The only floor that catches a table with a perfect shape and wrong values.

## When one fails

| Severity | Then |
|---|---|
| `error` | the build stops, nothing downstream runs, the owner hears |
| `warn` | the build goes on; it lands in the owner's queue. For drift, unless money moves on it |
| set aside | bad rows go to a side table with the reason; the owner reads it, and it has an end date |

**Show that each kind of test can fail:** plant a bad row in a scratch copy and watch it go red, once per kind. A suite that never failed is unproven, not clean.

## What to look for

- never failed in its whole history → `prove-assertion-can-fail`
- off "for now" for a quarter → `retire-disabled-assertion`
- `error` with no owner → `assign-assertion-owner`
- no freshness limit → `add-freshness-monitor`
- no row band, or a fixed floor a growing table always clears → `add-volume-band`
- money never compared with its source → `add-reconciliation-check`
- a limit nobody can explain → `derive-threshold-from-history`
- a side table nobody reads → `route-quarantine-reader`
- tests on staging, none on marts → `move-coverage-to-marts`

**Closure verbs:** `prove-assertion-can-fail`, `retire-disabled-assertion`, `assign-assertion-owner`, `add-freshness-monitor`, `add-volume-band`, `add-reconciliation-check`, `derive-threshold-from-history`, `route-quarantine-reader`, `move-coverage-to-marts`.

See also: [`data-contract`](data-contract.md), [`dimensional-model`](dimensional-model.md). Judged by `@data-quality-auditor`; gaps found by `data-test-scan`.
