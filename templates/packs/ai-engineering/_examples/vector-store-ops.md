---
name: vector-store-ops
description: 'Pattern: Vector Store Ops — the ANN index tuned to a stated recall/latency/scale target'
kind: ai-pattern
pack: ai-engineering
---
<!-- generated-from: templates/packs/ai-engineering/ai-patterns/vector-store-ops.md
     Do not hand-edit: edit the source, then validate-pack-consistency.sh --recopy-apply. -->

# Pattern: Vector Store Operations

> **Hard rule:** write the target first (recall@k, p95 time, number of vectors), then choose the index and its settings, then measure with the real filter on. The metric, dimension and normalisation match the embedding model. What is deleted at the source is gone from the index.

## Which index

| Vectors searched per query | Choose |
|---|---|
| up to some tens of thousands, or a filter that leaves that few | exact search: no index, full recall. Measure where it gets too slow on your machine |
| more, with updates | HNSW: good recall, more memory, slow to build |
| more, mostly fixed, memory is tight | IVF: build it **after** loading, lists near √n, build again as data grows |
| does not fit in memory | quantised or on disk, with a second pass on full vectors |

```sql
-- target: recall@10 >= 0.95 with the tenant filter, p95 < 60 ms, 2M rows, 1,536 dims, cosine
CREATE INDEX CONCURRENTLY chunks_embedding_hnsw
  ON chunks USING hnsw (embedding vector_cosine_ops) WITH (m = 16, ef_construction = 128);

BEGIN;
SET LOCAL hnsw.ef_search = 100;                   -- measured, see evals/retrieval/runs.md
SET LOCAL hnsw.iterative_scan = strict_order;     -- pgvector 0.8+: keeps looking when the filter drops rows
SELECT id, embedding <=> $1 AS distance           -- <=> goes with vector_cosine_ops, or the index is not used
FROM chunks WHERE tenant_id = $2 AND deleted_at IS NULL
ORDER BY embedding <=> $1 LIMIT 10;
COMMIT;
```

- Raise the search breadth first; it needs no rebuild. Build settings after that.
- **A filter that keeps few rows** is the usual silent loss: the index returns its nearest, the filter drops most. Ways out: a partition, partial index or namespace per large tenant; a filter-aware mode; exact search for small tenants.
- **Keyword search beside it** when people look for names, codes or numbers. Merge by rank, not by raw score.

## Keep it right

- Store the embedding model id and version on every row. A query with another id is refused.
- Changing model, dimension or metric: build the new index beside the old, fill it, compare recall, switch, keep the old for a day.
- Delete, edit, unshare, tenant removal: the vectors go in the same transaction, or through an outbox when the store is elsewhere. A nightly count compares source and index.
- Deleted rows stay in the graph until vacuum, compaction or a rebuild: schedule it.
- Watch: rows returned under the asked k, p95, index size against memory, age of the oldest row not yet embedded.

## What goes wrong

| Seen | Fix |
|---|---|
| millions of rows, no index | `add-ann-index` |
| settings nobody chose, no target | `tune-ann-params` |
| `<->` on a cosine index; raw vectors with inner product | `fix-distance-metric` |
| 3 rows back where 10 were asked | `fix-filtered-recall` |
| a removed document is still quoted | `add-index-refresh` |

**Closure verbs:** `add-ann-index`, `tune-ann-params`, `fix-distance-metric`, `fix-filtered-recall`, `add-index-refresh`.

Finds these: `vector-index-audit`. Measures: `retrieval-eval`. Each store's own words: `vector-index-audit` § `references/stores.md`.
