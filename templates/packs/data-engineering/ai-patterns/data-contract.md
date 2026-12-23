---
name: data-contract
description: 'Pattern: Data Contract (declared shape + semantics + version, and the three classes of change)'
kind: ai-pattern
pack: data-engineering
---

# Pattern: Data Contract

> **Hard rule:** Every source you do not control and every table you publish has a written, versioned contract: names, types, units, zones, allowed values, meaning, grain, freshness. Every change is sorted as additive, breaking, or same name with a new meaning. The third breaks nothing and moves every number.

**Use it** when another team, service or partner reads the table, or you load data you do not control. **Not** for a table with one reader in the same commit, or a scratch model with an end date.

**Settle first:** no contract yet: write one from what you see and call it a baseline; "the last load that worked" is not a contract · both versions known · the readers named (`lineage-trace`) · a judgment about meaning needs sample values, not only the schema.

## What it says

```yaml
version: 3
effective: 2026-02-01
owner: billing-data
grain: one row per invoice line
freshness: { warn_after: 6h, error_after: 12h }
columns:
  - { name: line_id, type: bigint, nullable: false }
  - { name: net, type: bigint, unit: minor units, currency_column: currency }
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

One change can be additive in shape and new in meaning. Report the worse.

**Find the third kind** by comparing values between two dates: the mean moves by 10, 100 or an exchange rate with the rows steady; a new value; more NULLs; the hours shifted; amounts that now end in 00. Each one found becomes a standing test.

## Giving notice

The notice is as long as the slowest reader's cycle: a partner that reads monthly needs more than a week.

1. Publish the new version beside the old one.
2. Move the readers, by name.
3. Remove the old one on the date in the contract.

For a new meaning, first decide whether past numbers are restated. If not, the series has a break on a date, and every reader is told.

## Where it is checked

When data arrives (bad rows are set aside), in the data tests, on a schedule against sources you do not control, and in review: a changed shape needs a new version in the same commit.

## What to look for

- a published table with no contract → `write-contract`
- a number with no unit, a time with no zone → `declare-units-and-timezone`
- a contract edited with no new version → `version-contract-change`
- allowed values with no test → `assert-accepted-values`
- a foreign source nobody compares → `schedule-schema-diff`
- a deprecation with no date → `date-the-deprecation`
- `select *` on a contracted source → `narrow-select-star`

**Closure verbs:** `write-contract`, `declare-units-and-timezone`, `version-contract-change`, `assert-accepted-values`, `schedule-schema-diff`, `date-the-deprecation`, `narrow-select-star`.

A new meaning closes with `version-contract-change` **and** the notice to its readers.

See also: [`data-quality-tests`](data-quality-tests.md), [`transformation-layers`](transformation-layers.md). Compared by `contract-diff`.
