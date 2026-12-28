---
name: data-quality-tests
description: 'Which data tests a consumed table needs (shape, time, likelihood, agreement with its source), what a failure does, and how to show that a test can fail.'
kind: ai-pattern
pack: data-engineering
---

# Pattern: Data Quality Tests

> **Hard rule:** Every table people read clears four floors: its shape is right, it is there and fresh, it is plausible, and it agrees with its source. Every test has a severity, an owner and a place its failure goes. A money table never compared with its source is not covered, however many column tests it has.

Not for scratch models with an end date, nor raw landing tables: test the staging model above them. Each limit comes from the table's own history or a stated business bound, never "5% is standard".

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

1. **Shape:** the key as a whole, never column by column; values the same as each `CASE`.
2. **Time:** freshness close to the load's rhythm (a seven-day limit on a daily table is decoration); rows within a band from history, because a load of zero rows passes every column test; history with one current row, no overlap, no gap.
3. **Likelihood:** NULL share, mix, mean and total against the last period. It catches cents turned to dollars on the day.
4. **Agreement:** rows and sums against the source. The only floor that catches a perfect shape with wrong values.

## When one fails

`error` stops the build and tells the owner. `warn` lands in the owner's queue: for drift, unless money moves on it. Set aside: bad rows go to a side table with the reason, a reader and an end date.

**Show that each kind of test can fail:** plant a bad row in a scratch copy, once per kind. A suite that never failed is unproven, not clean.

**Closure verbs:** `prove-assertion-can-fail` · `retire-disabled-assertion` (off "for now" for a quarter) · `assign-assertion-owner` · `add-freshness-monitor` · `add-volume-band` (none, or a fixed floor a growing table always clears) · `add-reconciliation-check` · `derive-threshold-from-history` · `route-quarantine-reader` · `move-coverage-to-marts` (tests on staging, none on marts).

Gaps found by `data-test-scan`, judged by `@data-quality-auditor`.
