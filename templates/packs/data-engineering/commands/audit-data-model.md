---
description: "Counts whether warehouse numbers are right: what one row is, joins that inflate, history, metrics defined twice. For dashboards that disagree or before a mart is shown. Not for loads, tests or exports (/audit-data-quality)."
kind: command
pack: data-engineering
allowed-tools: [Read, Write, Grep, Glob, Bash, Task]
---

# /audit-data-model [<scope>] [--layer mart|intermediate|staging]

A wrong number looks like a number: every claim here carries a count from this run, never a reading of the SQL. Every model in scope gets a row; one left out is named with the reason.

Writes one file, `ai/audits/data-model-audit-<date>.md`; no model, test or YAML changes. Counts run on duckdb outside the repository; a warehouse query needs a dry run and the person's limit (`grain-probe`).

## Four passes, model by model

Marts that people read come first. Ask once for what is not written down: tenant rule, zone, may closed periods change.

1. **Grain.** The sentence, the key, then `grain-probe`: rows, distinct keys, NULL keys. No sentence: `UNDECLARED`, with one proposed.
2. **Structure** ([`dimensional-model`](../ai-patterns/dimensional-model.md)): a balance summed over days, a ratio averaged or stored with no parts, history missing or broken, no unknown row.
3. **Joins.** For **every** join, rows before and after.
4. **Agreement.** The same dimension built twice; the same business word computed twice, dashboards included. Compute the difference over a real period and name both paths. The owner says which one is true.

For each finding, `lineage-trace` names who reads the wrong number today; `contract-diff` says whether an upstream change caused it. `@warehouse-modeler` tries to refute each row, then `@verifier` each BLOCKER and HIGH ([`refute-before-report.md`](../../../snippets/refute-before-report.md)).

## Report

One line per finding, opening with the model's full `path:line`: what is wrong, the counts, who sees it, the closing verb, the fix, the check. A wrong number on a live screen is a BLOCKER, however small the fix. Then the tables:

```
## /audit-data-model: <scope>, <date>    in scope N · audited N · not audited N (named)
| Model | Layer | Grain | Rows / distinct / NULL | Unique | Read by |
| Fact | Dimension | Join | Rows before → after | Expected | Verdict |
| Shared word | Defined at | True one | Difference |
BLOCKER (N) · REQUEST (N) · NIT (N) · UNKNOWN (N: what would settle each)
```

- "Probably unique", "a few duplicates": give the count or write `UNKNOWN` ([`hand-wave-grep.md`](../../../snippets/hand-wave-grep.md)).
- One verb per finding, from its pattern's `**Closure verbs:**` line (`dimensional-model`, `transformation-layers`, `semantic-layer`), so the next run can compare. None fits: it belongs elsewhere.
- A fix that changes past numbers says so: history restated through `/backfill-plan`, or a dated break that readers are told of.

End with `## What to do next` ([`review-action-plan.md`](../../../snippets/review-action-plan.md)): `/data-fix` closes the findings, `/audit-data-quality` runs the other detectors.
