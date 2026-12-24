---
name: rag-pipeline
description: 'Pattern: RAG Pipeline, retrieval quality is the whole game'
kind: ai-pattern
pack: ai-engineering
---

# Pattern: RAG Pipeline

> **Hard rule:** the search filters by tenant and permission **inside the store**, in the same query. Its recall is measured, with that filter on, before anyone tunes the prompt. When nothing good is found, the code says "no source" and does not call the model.

**Use it** when answers need facts that are private or change. **Not** when the whole corpus fits in the prompt, or when a plain query on rows answers it.

```ts
const q = await embed(question, { model: EMBED_MODEL, kind: "query" });     // the same model id as ingestion
const wide = await chunks.search({ vector: q, text: question, tenantId: session.tenantId, acl: session.groups, k: 40 });
const best = (await rerank(question, wide)).slice(0, 6);
if (best.length === 0 || best[0].score < MIN_SCORE) return { answer: null, reason: "no-source" };
const res = await gateway.complete({ system: ANSWER.system, user: assemble(question, best, 6_000), schema: AnswerWithSources, signal });
return keepOnlyRealSources(res, best);                                      // a cited id must be one we sent
```

1. **Split** along the document's own structure (heading, clause, function), some 200 to 800 tokens, small overlap. Keep title, path, source id, version, tenant and permissions on each piece. Tables and code stay whole. Start simple; change the size only against the labelled set.
2. **Embed** with one model for writing and asking, its id stored beside each vector. A new model means a new index beside the old one, then a switch. Some models want a different prefix for a question and for a document.
3. **Search** wide. Vectors miss names, codes and rare words, so add keyword search and merge the two rankings when questions hold them.
4. **Rerank** to a few. It cannot bring back what the search did not fetch.
5. **Assemble** within a token limit, best first, each piece with its id, marked as data. Text inside a document is never an instruction.
6. **Keep it true.** A deleted, edited or unshared document loses its old pieces in the same flow. A job repairs what was missed.

## Measure each step alone

| Step | Number |
|---|---|
| Search | recall@k, filter on and off, on 30 or more labelled questions |
| Rerank | share of useful pieces among those sent |
| Answer | supported by the pieces; source is right |
| Nothing found | "no source" on questions with no answer |

A wrong answer with the right piece in the context is a prompt fault. Without it, a search fault.

## What goes wrong

| Seen | Fix |
|---|---|
| top-k, then `filter(c => c.tenantId === …)` in code | `add-tenant-filter` in the store |
| two embedding model ids | `unify-embedding-model` |
| no labelled questions | `add-retrieval-eval` |
| everything found is pasted in | `add-context-budget`, `add-reranker` |
| the model answers from memory | `add-no-context-guard` |

**Closure verbs:** `add-retrieval-eval`, `tune-chunking`, `unify-embedding-model`, `add-reranker`, `add-tenant-filter`, `add-context-budget`, `add-no-context-guard`.

Finds these: `retrieval-eval`, `vector-index-audit`; whose documents: `llm-trust-scan` (security). Designs one: `@rag-architect`.
