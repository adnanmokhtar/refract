---
name: vector-index-audit
description: "Checks a vector index or embeddings (pgvector, Pinecone, Qdrant and others): no index at size, metric or embedding model that does not match, a narrow filter, deleted documents still found. Not for measuring recall (retrieval-eval)."
kind: skill
pack: ai-engineering
allowed-tools: [Read, Grep, Glob, Bash]
---
<!-- generated-from: templates/packs/ai-engineering/skills/vector-index-audit/SKILL.md
     Do not hand-edit: edit the source, then validate-pack-consistency.sh --recopy-apply. -->

# vector-index-audit

Find a vector index that is slow, returns the wrong neighbours, or still returns what was deleted. Read-only.

**About 40 files or fewer, or no shell:** read every file whole, migrations and setup scripts included, and mark each class `checked (manual)`. Larger: `bash <this skill's folder>/scripts/vector-index-audit.sh <root>`; its `== §` groups are places to read, `NOT-RUN` was not searched. Where each store keeps its settings: [`references/stores.md`](references/stores.md).

First one line per index, **for every table that holds a vector**: store, where it is defined, vectors (counted, or `NOT READ`), dimension, metric, index settings, search breadth, filter, embedding model at write and at query, target. The faults show as empty or unequal cells.

## Classes

- **§1 No index at size** (medium). Exact search is right on a small corpus: state the count. → `add-ann-index`
- **§2 Nobody chose the settings** (low; medium when a user waits on it): default settings **and** no written target **and** no measurement. A default alone is not a fault; never write "too low" without a measured number. → `tune-ann-params`
- **§3 The two sides do not match** (medium). Put the index definition, the write and the query side by side: metric (a cosine index does not even serve `<->`), normalising, dimension, query prefix, and **the embedding model id in code, env and deploy files**. A changed model with old vectors left in place mixes two spaces with no error. Safe: the model id stored beside each vector and read by both sides. → `fix-distance-metric`: build the new index beside the old, then switch.
- **§4 Narrow filter, wide index** (medium; high on a tenant or permission filter): breadth set for the whole corpus, recall never measured with the filter. Safe: a partition or namespace per tenant; filter-aware or iterative search. → `fix-filtered-recall`
- **§5 Deleted but still found** (high on a revoked right or an erasure; else medium). List every way a source changes: delete, soft delete, edit, unshare, plan end, tenant removal, bulk job, cascade. Does each remove or replace its vectors? An edit that adds new pieces and leaves the old is the same fault. Safe: a cascading foreign key in the same database; a filter at query time on the live row. → `add-index-refresh`
- **§R Not graded here.** Who may see what, and where the filter's value comes from: `llm-trust-scan` §6. List each vector query with its filter.

## Proof

V539 in [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § AI engineering. §1: plan and time at the real count. §2, §4: `retrieval-eval`'s recall, filter on and off. §3: neighbours on the labelled set before and after. §5: delete a seeded document, search for its exact text: absent. What clears a hit: [`precedents/ai-engineering.md`](../../../../snippets/precedents/ai-engineering.md).

## Report

The index lines first. Then one line per finding, opening with its full `path:line`: class, what comes back wrong or slow, the fix, the proof; `[report-with-fix]` when the proof ran, `[report-flagged]` when one link is open, such as an unread vector count. Then a line for **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)` or `blocked (<why>)`. A high row needs a second reader ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)), or is marked `self-verified`.
