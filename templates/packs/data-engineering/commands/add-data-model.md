---
description: "Adds a warehouse or dbt model (staging, intermediate, fact, dimension): grain first, in the style of its neighbours, with tests shown to fail. Not for app tables (/add-migration) or a whole subject's design (@warehouse-modeler)."
kind: command
pack: data-engineering
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /add-data-model <model-name> [--layer staging|intermediate|mart] [--grain "<one sentence>"]

One model that can be trusted the day it ships, in the shape of its nearest neighbour in the same layer; say why when you differ.

Changing what an existing model **means** is not this: run `contract-diff` and `lineage-trace` and treat it as a migration.

## 1. Settle first (one question at most)

- **Grain**, in one sentence, before any SQL. Does any key in the source make it unique?
- **Reader:** who, and for which decision. No reader: do not build it. How fresh?
- **History:** does anyone need the value as it was on the day? Then `@warehouse-modeler` decides the history type first.
- Does this number already exist in another model? Then reference it.

Stop and ask (per [`ask-policy.md`](../../../snippets/ask-policy.md)): the first model of its layer, no unique key, a metric that already exists, a stored table that adds cost with no limit agreed.

## 2. Write it

Layer, storage and incremental rules: [`transformation-layers`](../ai-patterns/transformation-layers.md). The header states grain, reader, freshness and why it is stored this way. Money as minor units or exact decimals with a currency; ratios as two columns.

**Tests in the same commit:** key unique and not NULL at `error`; join columns not NULL; links to each dimension; values equal to what each `CASE` handles; a minimum row count. Then its line in the catalog. A model it replaces stays until its readers have moved.

## 3. Prove it

1. `grain-probe` on the built model: no duplicate, no NULL key. Otherwise stop.
2. Every test ran. Plant one bad row in a scratch copy: the key test goes red (V553).
3. Facts without a dimension: none, or explained by the unknown row. Rows against the source at the same grain, difference explained.
4. Incremental: run it twice, same rows and totals; `incremental-load-scan` §1, §2, §5, §6 clear for it.
5. `data-test-scan` finds nothing on it; `lineage-trace` shows the upstreams you meant.
6. The `data` rows of [`standards-gate.md`](../../../snippets/standards-gate.md): `DATA-1`, and `DATA-4`, `DATA-5`, `DATA-13`, `QG-1` as touched.

## 4. Output

```
## /add-data-model: <name>
Layer: <…>   Grain: <…>   Materialization: <…>, because <…>   Neighbour followed: <path>
| Model | Layer | Grain | Probe | Tests | Red on a bad row | Run twice | Status |
| fct_order_lines | mart | one row per order line | unique | 6/6 | yes (V553) | same | READY |
Status: COMPLETE | INCOMPLETE: <which model, why>
```

`READY`: all of § 3 shown. `UNPROVEN`: something did not run. `FAILED`: duplicates, a red test, or a second run that changed totals. COMPLETE only when every row is READY.
