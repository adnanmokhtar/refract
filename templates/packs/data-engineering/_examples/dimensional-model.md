---
name: dimensional-model
description: 'How facts and dimensions are shaped: what one row is, how each measure adds up, how history is kept, and which joins are safe. For a total that is too big or two dashboards that disagree.'
kind: example
pack: data-engineering
---
<!-- generated-from: templates/packs/data-engineering/ai-patterns/dimensional-model.md
     Do not hand-edit: edit the source, then validate-pack-consistency.sh --recopy-apply. -->

# Pattern: Dimensional Model

> **Hard rule:** Every fact and dimension says in one sentence what one row is, and a count proves it. Every measure says how it adds up. Every join from a fact finds one row. A shared dimension has one table and one owner.

Not for the app's own tables, nor a flat extract with one reader. Which columns need their old value kept is a decision in `ai/decisions/dimension-history.md`.

## Grain

"One row per order line per shipment", written before the SQL. When the sentence and the key differ, the key is wrong; a key unique today by luck is not a grain. Two grains in one table, told apart by a NULL column, are two tables.

## Measures

| Measure | Adds up over | Wrong |
|---|---|---|
| Additive: revenue, pieces | everything | |
| Semi-additive: balance, stock | all but time | a sum over days; take the last one |
| Non-additive: rate, distinct count | nothing | an average of averages; keep both parts |

A transaction fact is never changed later: a correction is a new row. Only a process fact (one case moving through dated steps) is updated.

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

- History is decided per column, not per table.
- Three tests: one current row per business key, no overlap (facts double), no gap (facts vanish).
- One "unknown" row, so a fact with a missing or late key still joins.

## Joins and layout

Say what you expect, then count rows before and after. Real many-to-many goes through a bridge whose shares sum to one. A second `dim_customer` with another filter makes two dashboards disagree for ever: a mart's own view of it is a flag or a view, never a copy. Partition by the date readers filter on, mostly the event's, not the load's.

**Closure verbs:** `declare-grain` · `annotate-additivity` (summed but not marked, or semi-additive) · `split-ratio-columns` (`_rate`, `_pct` with no parts) · `add-scd2-current-assertion` · `conform-dimension` (built twice) · `add-unknown-member` · `repartition-on-event-time`.

Counted by `grain-probe`, judged by `@warehouse-modeler`.
