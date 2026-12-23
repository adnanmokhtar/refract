---
name: vector-index-audit
description: "Use when asked to check a vector index or embeddings (pgvector, Pinecone, Qdrant…): no index at size, unmatched metric or model, a narrow filter, deleted documents still found. Not for measuring recall (retrieval-eval)."
kind: skill
pack: ai-engineering
allowed-tools: [Read, Grep, Glob, Bash]
---

# vector-index-audit

Find a vector index that is slow, returns the wrong neighbours, or still returns what was deleted. Read-only.

## Run it

`bash <this skill's folder>/scripts/vector-index-audit.sh <root>`. Each `== § …: <count>` line opens a group of places to read, not findings. 0 means searched and empty; `NOT-RUN` means not searched. Where each store keeps its settings: [`references/stores.md`](references/stores.md).

**About 40 files or fewer, or no shell:** read every file whole, migrations and setup scripts included, put each class to it, mark it `checked (manual)`.

First fill one line per index: store, place it is defined, vectors (counted, or `NOT READ`), dimension, metric, index settings, search breadth, filter, embedding model at write and at query, target. The faults show as empty or unequal cells. **Do it for every index and every table that holds a vector.**

## Classes

**§1 No index at size** (medium). Every query measures every vector, on a corpus that is large or grows with no limit. Exact search is right on a small one: state the count. → `add-ann-index`

**§2 Nobody chose the settings** (low; medium when a user waits on it). Default build and search settings, **and** no written target for recall and time, **and** no measurement. A default alone is not a fault. Never write "too low" without a measured number. → `tune-ann-params`

**§3 The two sides do not match** (medium). Put three lines side by side: the index definition, the write, the query. Metric (`<->` with a cosine index is not even served by it); normalised on one side only; dimension; a query prefix on one side; **the embedding model id, in code, env and
deploy files, at write and at query**. A model that changed with old vectors left in place mixes two spaces with no error. Safe: the model id is stored beside each vector and both sides read it. → `fix-distance-metric`: build the new index beside the old, then switch.

**§4 Narrow filter, wide index** (medium; high on a tenant or permission filter). An approximate index with a `WHERE` that keeps few rows, breadth set for the whole corpus, recall never measured with the filter. Safe: a partition or namespace per tenant; filter-aware or iterative search. → `fix-filtered-recall`

**§5 Deleted but still found** (high on a revoked right or an erasure; else medium). List every way a source changes: delete, soft delete, edit, unshare, plan end, tenant removal, bulk job, cascade. Does each one remove or replace its vectors? An edit that adds new pieces and leaves the old is
the same fault. Safe: a foreign key with cascade in the same database; a filter at query time on the live row. → `add-index-refresh`

**§R Not graded here.** Who may see what, and where the filter's value comes from: `llm-trust-scan` §6. List each vector query with its filter.

## Proof

V539 in [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § AI engineering. §1: plan and time at the real count. §2, §4: `retrieval-eval`'s recall with the filter on and off. §3: neighbours on the labelled set before and after. §5: delete a seeded document, search for its exact text: absent.
What clears a hit: [`precedents/ai-engineering.md`](../../../../snippets/precedents/ai-engineering.md).

## Report

The index lines first. Then one line per finding, opening with its full `path:line`: class, what comes back wrong or slow, the fix, the proof. `[report-with-fix]` when the proof ran, `[report-flagged]` when one link is open, such as an unread vector count. Then one coverage line for **every** class:
`checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)` or `blocked (<why>)`. A high row is refuted by someone who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)), or marked `self-verified`.
