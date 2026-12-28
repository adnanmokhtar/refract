---
name: evals
description: 'Pattern: evals, the set of cases, scorers and CI gate that stop a bad prompt, model or retrieval change'
kind: ai-pattern
pack: ai-engineering
---
<!-- generated-from: templates/packs/ai-engineering/ai-patterns/evals.md
     Do not hand-edit: edit the source, then validate-pack-consistency.sh --recopy-apply. -->

# Pattern: Evals

> **Hard rule:** no LLM feature ships without a fixed set of cases, a threshold written down **before** the first run, and a CI job that turns red when a prompt, model or retrieval change drops below it. "It looked good" is not a score.

Tests with a stubbed model cover the wiring; they are not evals.

## The set

20 to 50 good cases beat 500 made-up ones: normal ones from real use with personal data removed, hard ones, and attacks. A person checks each expected answer. In git with a version; no case also stands in the prompt or in training data. **Every incident becomes a case** before it is fixed.

## Scorers

The cheapest that can tell: code (schema, field, number, tool called or not, source quoted), then a reference, then a model as judge, only for what code cannot see.

**A judge** gets a written scale with an example per grade, gives its reason before the grade, sees pairs in both orders, is another model than the one it grades, has a pinned id, and is compared with about 30 human grades before anyone trusts it.

Extraction: exact match per field, not one average. Classification: precision and recall per class. RAG: recall@k apart from faithfulness, and "no source" on questions with no answer. Agent: goal reached, tools called with what arguments, steps, cost.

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

- No `|| true`, no `continue-on-error`, no pipe that loses the exit code. The job is required.
- New feature: an absolute threshold. A change: not worse than the baseline by more than the noise, learned from three runs.
- The baseline is written from the main branch only. A lower threshold is a decision of its own, in its own change.
- **Prove the gate once:** break one case, see it red, put it back.

After release, score a small sample of live answers the same way, and turn the bad ones into cases.

**Closure verbs:** `add-eval-set`, `require-eval-diff`, `fix-judge-rubric`, `swap-judge-model`, `backfill-eval-from-incident`, `wire-regression-gate`, `gate-eval-in-ci`, `unmask-eval-exit`, `migrate-eval-platform`, `pin-eval-judge`, `split-eval-examples`, `add-adversarial-cases`.

Finds these: `eval-run`. Builds one: `/add-eval-set`.
