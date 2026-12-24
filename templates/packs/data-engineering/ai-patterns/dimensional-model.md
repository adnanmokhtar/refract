---
name: dimensional-model
description: 'Pattern: Dimensional Model (declared grain, fact types, measure additivity, SCD, conformed dimensions)'
kind: ai-pattern
pack: data-engineering
---

# Pattern: Dimensional Model

> **Hard rule:** Every fact and dimension says in one sentence what one row is, and a count proves it. Every measure says how it adds up. Every join from a fact finds one row. A shared dimension has one table and one owner.

**Use it** for any table people analyse, when two dashboards disagree, or a total is too big. **Not** for the app's own tables, nor a flat extract with one source and one reader.

**Settle first:** the grain (everything follows from it) · which columns need their old value kept (`ai/decisions/dimension-history.md`) · whether the tenant is part of every key · how late rows come.

## Grain

"One row per order line per shipment." Written before the SQL. The key serves the sentence: when they differ, the key is wrong. A key that is unique today by luck is not a grain. Two grains in one table, told apart by a NULL column, are two tables: split them.

## Facts and measures

| Fact | One row is | Changed later? |
|---|---|---|
| Transaction | something that happened | no; corrections are new rows |
| Period snapshot | a state at the end of a day or month | no |
| Process | one case moving through steps, with a date for each | yes |

| Measure | Adds up over | Wrong |
|---|---|---|
| Additive: revenue, pieces | everything | |
| Semi-additive: balance, stock | all but time | a sum over days; take the last one |
| Non-additive: rate, distinct count | nothing | an average of averages; keep both parts |

## Keys and history

```sql
-- One row per customer per period in which the tracked columns held.
create table dim_customer (
  customer_sk  bigint primary key,       -- made here; facts join on it
  customer_id  bigint not null,          -- the business key: NOT unique in this table
  tier         text   not null,          -- history kept: orders count under the tier of their day
  display_name text,                     -- overwritten: nobody reports by the old name
  valid_from   timestamptz not null,
  valid_to     timestamptz not null default 'infinity',
  is_current   boolean not null
);
-- A fact finds the row of its own day:
--   on c.customer_id = o.customer_id and o.ordered_at >= c.valid_from and o.ordered_at < c.valid_to
```

- Whether history is kept is decided per column, not per table.
- Three tests: one current row per business key, no overlap (facts double), no gap (facts vanish).
- One "unknown" row, so a fact with a missing or late key still joins.

## Joins

Say what you expect, then count rows before and after. More: fan-out, the total is inflated. Fewer: rows lost. Real many-to-many goes through a bridge whose shares sum to one.

## Shared dimensions and layout

A second `dim_customer` with another filter makes two dashboards disagree for ever. A mart's own view of it is a flag or a view, never a copy. Partition by the date that readers filter on, mostly the event's, not the load's. Cluster by what the query history shows.

## What to look for

- no grain sentence → `declare-grain`
- a sum over a measure not marked, or marked semi-additive → `annotate-additivity`
- `_rate`, `_pct`, `_ratio` with no parts → `split-ratio-columns`
- history with no "one current row" test → `add-scd2-current-assertion`
- the same dimension or word built twice → `conform-dimension`
- a NULL key and no unknown row → `add-unknown-member`
- partitioned by load time, filtered by event time → `repartition-on-event-time`

**Closure verbs:** `declare-grain`, `annotate-additivity`, `split-ratio-columns`, `add-scd2-current-assertion`, `conform-dimension`, `add-unknown-member`, `repartition-on-event-time`.

See also: [`transformation-layers`](transformation-layers.md), [`semantic-layer`](semantic-layer.md), [`data-quality-tests`](data-quality-tests.md). Counted by `grain-probe`, judged by `@warehouse-modeler`.
