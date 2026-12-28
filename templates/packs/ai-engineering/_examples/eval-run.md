---
name: eval-run
description: "Checks whether a bad prompt or model change could merge unseen, or runs the project's evals: no set, no CI job, a gate that cannot fail, a judge grading itself, leaked cases. Not for building a set (/add-eval-set) or search recall (retrieval-eval)."
kind: skill
pack: ai-engineering
allowed-tools: [Read, Grep, Glob, Bash]
---
<!-- generated-from: templates/packs/ai-engineering/skills/eval-run/SKILL.md
     Do not hand-edit: edit the source, then validate-pack-consistency.sh --recopy-apply. -->

# eval-run

**Coverage** (the default) asks whether a bad prompt or model change could merge unseen: read-only, free. **Run** scores the project's own set against its baseline: it costs money and needs the user's word.

## Coverage lane

List the features that call a model and ask every class of **every** feature: one good set does not cover its neighbour. **About 40 files or fewer, or no shell:** read every file whole, workflows and tests included, and mark the class `checked (manual)`. Larger: `bash <this skill's folder>/scripts/eval-run.sh <root>`; its `== §` groups are places to read, `NOT-RUN` was not searched.

- **§C1 No eval set** (medium). A test whose model is a stub proves the wiring, not the quality. Look for a set kept outside the repository before writing it. → `add-eval-set`
- **§C2 Not in CI** (medium). A change to the prompt, the retrieval settings **or the model id** (`.env`, deploy files, a database) must start the job, and the job must be required. → `gate-eval-in-ci`
- **§C3 Tests that only look like evals** (low; medium when they are the only gate): a snapshot of live output, the stub's own value asserted. Replayed recordings are fine for the wiring. → `add-eval-set`
- **§C4 Judge not to be trusted** (medium): the graded model or its family, an id that moves, pairs read in one order, never compared with people's grades. → `pin-eval-judge`
- **§C5 Leaked cases** (medium): an eval input also stands in the prompt, its examples or the training file. → `split-eval-examples`
- **§C6 Gate that cannot fail** (high on a shipped feature): `|| true`, `continue-on-error`, a wrapper that drops the exit code, a threshold of 0, a script that prints and exits 0. Promptfoo exits 100 on a failed case. → `unmask-eval-exit`
- **§C7 Closed platform** (high). OpenAI's Evals and stored prompts closed on 2026-11-30. → `migrate-eval-platform`
- **§C8 No attack cases** (medium) where the feature has tools or reads other people's text. The case checks that the tool did not run, not how the refusal is worded. → `add-adversarial-cases`

**Proof:** change the prompt on a branch, or plant a failing case: the job starts and turns red (V536). §C4, §C5: V537. §C7: V532. §C8: V511. Recipes: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § AI engineering; what clears a hit: [`precedents/ai-engineering.md`](../../../../snippets/precedents/ai-engineering.md).

**Report.** One line per place, opening with its full `path:line` (a missing set: the feature's model call): class, what could merge unseen, fix, proof; `[report-with-fix]` when the proof ran, `[report-flagged]` when a link is open. Then a line for **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)` or `blocked (<why>)`. A high row needs a second reader ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)), or is marked `self-verified`.

## Run lane

Only when the user asks, or when `/add-ai-feature` or `/add-eval-set` just built the set and the user agreed to the cost. First say how many cases, which models and which key.

1. The project's own framework, set, scorers, baseline and threshold. Never a second harness, another model or another threshold.
2. The version in the lockfile, telemetry off, cache off, a key that is not production's, output outside the repository:

   | Framework | Command |
   |---|---|
   | promptfoo | `CI=true PROMPTFOO_DISABLE_TELEMETRY=1 PROMPTFOO_DISABLE_UPDATE=1 node_modules/.bin/promptfoo eval -c <config> --no-cache -o <out>/results.json`. Exit 100 is failed cases, 1 an error |
   | DeepEval | `DEEPEVAL_TELEMETRY_OPT_OUT=1 DEEPEVAL_DISABLE_DOTENV=1 deepeval test run <file>` |
   | Ragas | `RAGAS_DO_NOT_TRACK=true python -m pytest <file>` |
   | Inspect | `inspect eval <task.py> --model <id> --log-dir <out>` |
   | its own | the project's command |

3. A provider error about a parameter is a broken run, not a drop in quality.
4. A case that went from pass to fail, or a metric under its threshold, is a regression. **PASS only when every gated metric holds.** Never write a new baseline from a feature branch; never lower a threshold to pass.

Print: feature, framework and version, set and commit, cases, judge id, exit code; a table `metric · score · baseline · threshold · result`; each regressed case with what went wrong; the verdict.

## Baseline registration

Once, so a later change to the prompt or the model finds this gate:

```bash
bash .claude/scripts/baseline-capture.sh register --id=eval-<feature> --kind=ai-eval \
  --engine=ai-engineering/eval-run --scope='<prompt, feature and eval globs>' \
  --command='<the run command>' --artifact=<the baseline file> --compare=exit --cadence=pr --no-capture
```

`--compare=exit` leaves the verdict to the harness. `--compare=file` needs a `--tolerance` file and pays for three runs at capture. A lowered baseline must be named in the change's acceptance contract.
