---
name: transformation-layers
description: 'Pattern: Transformation Layers (staging / intermediate / mart, materialization choice, incremental correctness)'
kind: ai-pattern
pack: data-engineering
---

# Pattern: Transformation Layers

> **Hard rule:** Only staging reads raw sources. Shared joins live in the middle. People read marts. Every model names its upstream through the framework, and every incremental states its key, its filter, its lookback and when it is rebuilt.

**Use it** when you add or tidy a model, a rebuild got too slow, or the same join stands in two marts. **Not** for one query with one reader.

**Settle first:** how fresh and for whom · how late rows come · may closed periods change · the cost limit, when you store more.

## The layers

| Layer | Reads | Does | Never |
|---|---|---|---|
| Staging | one source table each | rename, cast, turn "-1" and "" into NULL, dedupe to the source's grain | join sources, apply business rules |
| Intermediate | staging, intermediate | joins and rules that more than one mart needs | get shown to people |
| Mart | intermediate, staging | facts and dimensions in the business's words | read a raw source |

Staging is dull on purpose: when a source renames a column, one file changes.

## How to store it

| Case | Choose |
|---|---|
| rename and cast, cheap | view |
| read by several, costly | table |
| large, mostly added to, dated | incremental |
| the source keeps no history and you need it | snapshot |
| one reader a month | view |

Write the reason beside the model.

## An incremental that is right

```sql
{{ config(materialized='incremental', unique_key='event_id',
          incremental_strategy='merge', on_schema_change='append_new_columns') }}
-- key: event_id, tested unique and not null
-- lookback: 3 days; the slowest partner file came after 41 hours (last 90 days)
-- rebuild when: the key or the amount rule changes
select event_id, account_id, occurred_at, amount_minor, currency
from {{ ref('stg_events') }}
{% if is_incremental() %}
where occurred_at >= (select max(occurred_at) from {{ this }}) - interval '3 days'
{% endif %}
qualify row_number() over (partition by event_id order by occurred_at desc, source_seq desc) = 1
```

- The filter is on the source's time, not the load time, and `>=`.
- The lookback is measured. The merge makes reading rows again harmless.
- The dedup order is full, so each run picks the same winner.
- A rebuild gives the same rows. If it cannot, that is written down.

A change of name is three steps: ship the new model, move the readers that `lineage-trace` names, then remove the old one.

## What to look for

- `select *` past staging → `narrow-select-star`
- a physical table name in a model → `use-reference-function`
- an incremental filter on a load time → `fix-incremental-predicate`
- no lookback → `add-lookback-window`
- a scheduled model nobody reads → `retire-unconsumed-model`
- the same `CASE` in two marts → `consolidate-duplicate-case`
- more than three views under a dashboard → `flatten-view-chain`
- a typed date as "start of data" → `parameterise-start-date`

**Closure verbs:** `narrow-select-star`, `use-reference-function`, `fix-incremental-predicate`, `add-lookback-window`, `retire-unconsumed-model`, `consolidate-duplicate-case`, `flatten-view-chain`, `parameterise-start-date`.

See also: [`dimensional-model`](dimensional-model.md), [`semantic-layer`](semantic-layer.md), [`data-contract`](data-contract.md). Written by `@analytics-engineer`.
