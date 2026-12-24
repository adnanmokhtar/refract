---
name: retrieval-eval
description: "Use when asked whether RAG or search finds the right text: recall never measured, or not with the tenant filter, and answers given with nothing found. Not for index settings (vector-index-audit) or answers (eval-run)."
kind: skill
pack: ai-engineering
allowed-tools: [Read, Grep, Glob, Bash]
---

# retrieval-eval

Judge the search on its own, before the model writes. The reading part always runs and is free. The measuring part needs a labelled set and the user's word, because it pays for embeddings.

## Run it

`bash <this skill's folder>/scripts/retrieval-eval.sh <root>`. Each `== § …: <count>` line opens a group of places to read, not findings. 0 means searched and empty; `NOT-RUN` means not searched.

**About 40 files or fewer, or no shell:** read every file whole, put each class to it, mark it `checked (manual)`. Follow each retriever from the route to the model call: query, filter, top-k, rerank, prompt. Ask every class of **every** retriever, the agent's search tool included.

## Classes

**§1 Never measured** (medium). No labelled questions (question → the pieces that hold the answer), or no written target. → `add-retrieval-eval`

**§2 Too much comes back** (low). What share of the returned pieces is of use? High recall with low precision: the reranker or top-k does no work. Low recall with high precision: whole parts of the corpus are missed. Name the formula used.

**§3 The filter breaks recall** (medium; high on a permission filter). Was recall measured **with** the tenant or permission filter on? A narrow filter on an approximate index returns few or wrong rows and no error. A filter in code after top-k returns fewer than asked. → `fix-filtered-recall`

**§4 Nobody knows which step failed** (low). For each wrong answer: was the right piece in the context? Not there: search, chunking or index, and no prompt will fix it. There: prompt or assembly.

**§5 Answers with nothing found** (medium). What happens at zero rows, and at rows with a poor score? A sentence in the prompt is not a guard. Safe: code returns "no source" before the model is called. → `add-no-context-guard`

**§R Not graded here.** Whose documents the filter lets through, and where its value comes from: `llm-trust-scan` §6. List each search with its filter. Security pack not installed: say so.

## Measure

1. **The labelled set.** 30 or more real questions, the right pieces named by a person, with some exact terms, some narrow tenants and some the corpus cannot answer. In git, with a version. **Never make up a set and score against it.** No set: §1 is the finding, and the first
   step is the list of questions to label.
2. **The production path.** Call the function the feature calls: same embedding model and query prefix, filters, top-k, reranker. A second retriever measures itself.
3. **Twice:** without the filter and with it. Every number carries k, n, filter on or off, and the set's version. A recall without them is not reported. No target: the result is `UNSTATED`, never PASS.
4. **List each miss:** question, the right piece, what came back.
5. **Tune one thing at a time** and write each run down: knob, value, recall both ways, precision, p95 time. top-k (wide search, narrow rerank), chunk size (needs a new embedding run), reranker (cannot bring back what was not fetched), keyword and vector mix (names, codes), search
   breadth (tune with the filter on).

**Proof:** V539 in [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § AI engineering: recall with and without the filter at the target; a question with no answer returns "no source" and the model stub is never called. What clears a hit:
[`precedents/ai-engineering.md`](../../../../snippets/precedents/ai-engineering.md).

## Report

One line per place, opening with its full `path:line`: class, what the user is shown, the fix, the proof. `[report-with-fix]` when it was measured or proved, `[report-flagged]` when not. With a run: `recall@<k> = <value> (n = <n>, set <version>, filter <on|off>, target <t>)` and the
misses. Then one coverage line for **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)` or `blocked (<why>)`. A high row is refuted by someone who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)), or marked `self-verified`.
