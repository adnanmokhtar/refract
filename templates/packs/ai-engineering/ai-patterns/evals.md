---
name: evals
description: 'Pattern: Evals, the regression gate for LLM features'
kind: ai-pattern
pack: ai-engineering
---

# Pattern: Evals

> **Hard rule:** no LLM feature ships without a fixed set of cases, a threshold written down **before** the first run, and a CI job that turns red when a prompt, model or retrieval change drops below it. "It looked good" is not a score.

**Use it** for every feature that calls a model. Plain unit tests with a stubbed model still cover the wiring around it; they are not evals.

## The set

- Three kinds of case: normal ones taken from real use (with personal data removed), hard ones (empty, long, other language, contradicting), and attacks (text that tries to turn the model, a tool it must not run).
- 20 to 50 good cases beat 500 made up ones. A person checks each expected answer.
- In git with a version. A case never also stands in the prompt or in training data.
- **Every incident becomes a case** before it is fixed.

## Scorers: the cheapest that can tell

1. Code: schema valid, field equal, number within range, tool called or not called, source quoted.
2. Overlap with a reference, for closed answers.
3. A model as judge, only for what code cannot see: tone, faithfulness, use.

**A judge** gets a written scale with an example per grade, gives its reason before the grade, sees pairs in both orders, is another model than the one it grades, has a pinned id, and is compared with about 30 human grades before anyone trusts it. Write the agreement down.

| Task | Measure |
|---|---|
| Extraction | exact match per field, not one average |
| Classification | precision and recall per class |
| RAG | recall@k apart from faithfulness; "no source" on questions with no answer |
| Agent | goal reached, steps, tools called with what arguments, cost |
| Summary | facts kept, nothing added |

## The gate

```yaml
on: pull_request                     # no `paths:` here: a required check that is skipped by it stays Pending for ever
jobs:
  evals:
    runs-on: ubuntu-latest
    timeout-minutes: 15
    steps:
      - uses: actions/checkout@<full commit sha>
        with: { fetch-depth: 0 }
      - id: touched                  # a git error also runs the evals
        run: git diff --quiet "origin/$GITHUB_BASE_REF...HEAD" -- src/ai prompts evals 'config/models.*' package-lock.json || echo "run=yes" >> "$GITHUB_OUTPUT"
      - if: steps.touched.outputs.run == 'yes'
        run: npm ci
      - if: steps.touched.outputs.run == 'yes'
        run: node_modules/.bin/promptfoo eval -c evals/invoice/promptfooconfig.yaml --no-cache
        env:
          CI: "true"
          PROMPTFOO_DISABLE_TELEMETRY: "1"
          PROMPTFOO_DISABLE_UPDATE: "1"
          PROVIDER_API_KEY: ${{ secrets.EVAL_API_KEY }}   # a key with a low spend limit
```

- The exit code reaches the job: no `|| true`, no `continue-on-error`, no pipe that loses it. The job is required.
- New feature: an absolute threshold. A change: not worse than the baseline by more than the noise. Run three times to learn the noise.
- The baseline is written from the main branch only. A lower threshold is a decision of its own, in its own change.
- **Prove the gate once:** break one case, see it red, put it back.

After release, score a small sample of live answers the same way, and turn the bad ones into cases.

## What goes wrong

| Seen | Fix |
|---|---|
| a model call and no set | `add-eval-set` |
| a set nobody runs, or paths that miss the prompt | `gate-eval-in-ci` |
| the job is green whatever happens | `unmask-eval-exit` |
| the model grades itself, or the judge's id moves | `pin-eval-judge`, `swap-judge-model` |
| an example in the prompt is also a case | `split-eval-examples` |
| tools, and no attack case | `add-adversarial-cases` |

**Closure verbs:** `add-eval-set`, `require-eval-diff`, `fix-judge-rubric`, `swap-judge-model`, `backfill-eval-from-incident`, `wire-regression-gate`, `gate-eval-in-ci`, `unmask-eval-exit`, `migrate-eval-platform`, `pin-eval-judge`, `split-eval-examples`, `add-adversarial-cases`.

Finds these: `eval-run`. Builds one: `/add-eval-set`.
