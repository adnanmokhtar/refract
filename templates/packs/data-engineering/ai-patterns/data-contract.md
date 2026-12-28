---
name: data-contract
description: 'What a published or bought-in table promises (shape, units, zones, meaning, freshness, version), the three kinds of change to it, and how much notice each needs.'
kind: ai-pattern
pack: data-engineering
---

# Pattern: Data Contract

> **Hard rule:** Every source you do not control and every table you publish has a written, versioned contract. Every change is sorted as additive, breaking, or same name with a new meaning. The third breaks nothing and moves every number.

Not for a table with one reader in the same commit. No contract yet: write one from what you see and call it a baseline.

```yaml
version: 3
effective: 2026-02-01
owner: billing-data
grain: one row per invoice line
freshness: { warn_after: 6h, error_after: 12h }
columns:
  - { name: net, type: bigint, nullable: false, unit: minor units, currency_column: currency }
  - { name: issued_at, type: timestamptz, zone: UTC }
  - name: status
    type: text
    values: [open, closed]
    meaning: closed is paid OR written off
```

Unit, zone and meaning are what a schema dump lacks, and what goes wrong most.

## Three kinds of change

| Kind | Examples | What readers feel |
|---|---|---|
| Additive | a new optional column, a wider type | nothing, unless they use `select *` |
| Breaking | removed, renamed, narrower, now required, new grain | a loud failure |
| New meaning | cents to dollars, another zone or currency, a new status that falls in `else`, a flag that starts being filled | **nothing fails**; finance finds it weeks later |

One change can be additive in shape and new in meaning: report the worse. The third kind is found by comparing values between two dates (`contract-diff` §5); each one found becomes a standing test.

## Giving notice

New version beside the old one, readers moved by name, the old one removed on the contract's date. The notice is as long as the slowest reader's cycle: a partner that reads monthly needs more than a week. For a new meaning, first decide whether past numbers are restated; if not, the series has a break on a date, and every reader is told.

**Closure verbs:** `write-contract` (published with none) · `declare-units-and-timezone` · `version-contract-change` (edited with no new version; a new meaning also needs the notice) · `assert-accepted-values` · `schedule-schema-diff` (a foreign source nobody compares) · `date-the-deprecation` · `narrow-select-star`.
