---
name: retrieval-eval
description: "Checks and measures whether RAG or semantic search finds the right text: recall never measured, or not with the tenant filter on, answers given when nothing was found. Not for index settings (vector-index-audit) or the answers themselves (eval-run)."
kind: skill
pack: ai-engineering
allowed-tools: [Read, Grep, Glob, Bash]
---
<!-- generated-from: templates/packs/ai-engineering/skills/retrieval-eval/SKILL.md
     Do not hand-edit: edit the source, then validate-pack-consistency.sh --recopy-apply. -->

# retrieval-eval

Judge the search on its own, before the model writes. Reading is free and always runs. Measuring needs a labelled set and the user's word, because it pays for embeddings.

**About 40 files or fewer, or no shell:** read every file whole, mark each class `checked (manual)`. Larger: `bash <this skill's folder>/scripts/retrieval-eval.sh <root>`; its `== §` groups are places to read, `NOT-RUN` was not searched. Follow **every** retriever, the agent's search tool included, from the route to the model call: query, filter, top-k, rerank, prompt.

## Classes

- **§1 Never measured** (medium): no labelled questions (question → the pieces that hold the answer), or no written target. → `add-retrieval-eval`
- **§2 Too much comes back** (low). High recall with low precision: the reranker or top-k does no work. Low recall with high precision: whole parts of the corpus are missed. Name the formula used.
- **§3 The filter breaks recall** (medium; high on a permission filter). A narrow filter on an approximate index returns few or wrong rows and no error; a filter in code after top-k returns fewer than asked. Was recall measured **with** the filter on? → `fix-filtered-recall`
- **§4 Nobody knows which step failed** (low). For each wrong answer: was the right piece in the context? Not there: search, chunking or index, and no prompt will fix it. There: prompt or assembly.
- **§5 Answers with nothing found** (medium), at zero rows and at rows with a poor score. A sentence in the prompt is not a guard; code returns "no source" before the model is called. → `add-no-context-guard`
- **§R Not graded here.** Whose documents the filter lets through, and where its value comes from: `llm-trust-scan` §6. List each search with its filter. Security pack not installed: say so.

## Measure

1. **The labelled set:** 30 or more real questions, the right pieces named by a person, with some exact terms, some narrow tenants and some the corpus cannot answer; in git, versioned. **Never make up a set and score against it.** No set: §1 is the finding, and the first step is the list of questions to label.
2. **The production path:** the function the feature calls. A second retriever measures itself.
3. **Twice,** without the filter and with it. Every number carries k, n, filter on or off and the set's version, or it is not reported. No target: `UNSTATED`, never PASS.
4. **Each miss:** question, the right piece, what came back.
5. **Tune one thing at a time** and write each run down: knob, value, recall both ways, precision, p95 time. Chunk size needs a new embedding run; a reranker cannot bring back what was not fetched; keyword search helps names and codes; search breadth is tuned with the filter on.

**Proof:** V539 in [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § AI engineering: recall both ways at the target; a question with no answer returns "no source" and the model stub is never called. What clears a hit: [`precedents/ai-engineering.md`](../../../../snippets/precedents/ai-engineering.md).

## Report

One line per place, opening with its full `path:line`: class, what the user is shown, the fix, the proof; `[report-with-fix]` when it was measured or proved, `[report-flagged]` when not. With a run: `recall@<k> = <value> (n = <n>, set <version>, filter <on|off>, target <t>)` and the misses. Then a line for **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)` or `blocked (<why>)`. A high row needs a second reader ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)), or is marked `self-verified`.
