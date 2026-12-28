---
description: "Tests a prompt or model change by running the saved cases through the real builder and real model, before and after, and grading the answers. Costs money."
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# /prompt-eval [--case=<id>] [--runs=<n>]

Did this prompt or model change make answers better, worse or dearer? Real builder, real model, saved cases.

- **The project's own eval**: its script in the manifest, or a folder such as `evals/` or `test/prompt-eval/`. None: say so, and offer to write the first ten cases from real, cleaned conversations. Never invent cases on the spot and grade those.
- **No API key: stop.** Never answer in the model's place, never use a stub.
- **Say the price first**: cases × runs × tokens × price. Fixture data only, never a production tenant.

Run the version on the base branch, then the change, with the same cases and settings. Answers vary: three runs per case, or `--runs`; one pass out of three is not a pass. Grade with code first (schema, length, required and forbidden words, figures against the fixture, tool called); a model judges only what code cannot see, by a written rule per case, and you read some of its marks. Read every failed answer, and three that passed.

Among the cases: the user's text gives orders to the model; the context is empty; the context is over the budget; every failure met in production.

## Report

```
## /prompt-eval: <PASS | FAIL | NOT RUN (<why>)>   prompt <old> → <new> · model <id> · <n> cases × <n> runs · <cost>
| Case | Before | After | Tokens in/out, before → after | What changed |
Worse: <case id>  <the line of the answer that breaks the rule>
```

Token counts are the provider's. **FAIL**: a required case fails, or one that passed no longer does, even when the average went up. Never edit a case or its rule to make a change pass; a wrong case is fixed in its own commit, with the reason. Save the run beside the cases with prompt version, model and date.
