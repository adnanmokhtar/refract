---
name: transformation-layers
description: 'Where a warehouse model belongs (staging, intermediate, mart), how to store it, and what makes an incremental right. For a new model, a rebuild that got slow, or the same join in two marts.'
kind: ai-pattern
pack: data-engineering
---

# Pattern: Transformation Layers

> **Hard rule:** Only staging reads raw sources. Shared joins live in the middle. People read marts. Every model names its upstream through the framework, and every incremental states its key, its filter, its lookback and when it is rebuilt.

- **Staging:** one source table each; rename, cast, turn "-1" and "" into NULL, dedupe to the source's grain. No joins, no business rules: when a source renames a column, one file changes.
- **Intermediate:** joins and rules more than one mart needs; never shown to people.
- **Mart:** facts and dimensions in the business's words; never reads a raw source.

**Stored as:** view when cheap or read once a month; table when costly and read by several; incremental when large, mostly added to and dated; snapshot when the source keeps no history and you need it. The reason stands beside the model.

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
- The lookback is measured; the merge makes reading rows again harmless.
- The dedup order is full, so each run picks the same winner.
- A rebuild gives the same rows. If it cannot, that is written down.

A change of name: ship the new model, move the readers `lineage-trace` names, then remove the old one.

**Closure verbs:** `narrow-select-star` (past staging) · `use-reference-function` · `fix-incremental-predicate` (filters on a load time) · `add-lookback-window` · `retire-unconsumed-model` · `consolidate-duplicate-case` · `flatten-view-chain` (more than three views under a dashboard) · `parameterise-start-date`.
