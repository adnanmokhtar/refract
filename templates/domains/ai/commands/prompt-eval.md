---
description: "Use when asked to test, check or compare a prompt or model change: runs the saved cases through the real builder and the real model and grades the answers. Costs money."
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# /prompt-eval [--case=<id>] [--runs=<n>]

Did this prompt or model change make answers better, worse or dearer? Real builder, real model, saved cases.

## Before it runs

- **Find the project's eval**: its script in the manifest, or a folder such as `evals/` or `test/prompt-eval/`. None: say so, and offer to write the first ten cases from real, cleaned conversations. Do not invent cases on the spot and grade those.
- **No API key: stop.** Never answer in the model's place, never use a stub.
- **Say the price first**: cases × runs × tokens × price. Fixture data only, never a production tenant.

## Run

1. Run the cases on the version now on the base branch, then on the change. Same cases, same model settings. If the old results are saved for the same model and cases, reuse them.
2. Answers vary: run each case three times, or `--runs`. One pass out of three is not a pass.
3. Grade with code first: schema, length, words that must or must not be there, figures against the fixture, tool called. Use a model as judge only for what code cannot see, with a written rule per case, and read some of its marks yourself.
4. Read every failed answer, and three that passed.

Each case says what it needs: facts right (price, stock, date from the fixture), nothing made up, right language and tone, stays on the task, refuses what it should, no personal data. Keep at least one case where the user's text gives orders to the model, one with empty context, one over the budget. A failure met in production becomes a case.

## Report

```
## /prompt-eval: <PASS | FAIL | NOT RUN (<why>)>   prompt <old> → <new> · model <id> · <n> cases × <n> runs · <cost>
| Case | Before | After | Tokens in/out, before → after | What changed |
Worse: <case id>  <the line of the answer that breaks the rule>
```

- Every result names its case id and the token counts the provider returned.
- **FAIL**: a required case fails, or did pass and no longer does, even when the average went up.
- Never edit a case or its rule to make a change pass. A wrong case is fixed in its own commit, with the reason.
- Save the run beside the cases, as the project does, with the prompt version, model and date.
