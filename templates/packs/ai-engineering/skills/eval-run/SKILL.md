---
name: eval-run
description: "Use when asked whether AI quality is guarded, or to run the evals: no set, no CI job, a gate that cannot fail, a judge grading itself, leaked cases. Not for building a set (/add-eval-set) or search recall (retrieval-eval)."
kind: skill
pack: ai-engineering
allowed-tools: [Read, Grep, Glob, Bash]
---

# eval-run

Two lanes. **Coverage** (the default) asks whether a bad prompt or model change could merge unseen: read-only, free. **Run** runs the project's own set against its baseline: it costs money and needs the user's word.

## Coverage lane

`bash <this skill's folder>/scripts/eval-run.sh <root>`. Each `== § …: <count>` line opens a group of places to read, not findings. 0 means searched and empty; `NOT-RUN` means not searched.

**About 40 files or fewer, or no shell:** read every file whole, workflows and tests included, put each class to it, mark it `checked (manual)`.

First list the features that call a model. **Ask every class of every feature:** one good set does not cover its neighbour.

**§C1 No eval set** (medium). No fixed cases scored against today's prompt and model. A test whose model is a stub proves the wiring, not the quality. Look for a set kept elsewhere before you write it. → `add-eval-set`

**§C2 Not in CI** (medium). Which job runs it, on which events and paths? A change to the prompt file, the model id (`.env`, deploy files, a database) or the retrieval settings must start it, and the job must be required. → `gate-eval-in-ci`

**§C3 Tests that only look like evals** (low; medium when they are the only gate). A snapshot of live output; an assertion that the stub's own value came back. Safe: replayed recordings for the wiring. → `add-eval-set`

**§C4 Judge not to be trusted** (medium). The judge is the model it grades or its family, its id moves, pairs are read in one order, or nobody compared it with people's grades. → `pin-eval-judge`

**§C5 Leaked cases** (medium). An eval input also stands in the prompt, its examples or the training file. → `split-eval-examples`

**§C6 Gate that cannot fail** (high on a shipped feature). `|| true`, `continue-on-error`, a wrapper that drops the exit code, a threshold of 0, a script that prints and exits 0. Promptfoo exits 100 on a failed case. → `unmask-eval-exit`

**§C7 Closed platform** (high). OpenAI's Evals and stored prompts closed on 2026-11-30. → `migrate-eval-platform`

**§C8 No attack cases** (medium). The feature has tools or reads other people's text, and its set never tries to turn it. The case must check that the tool was not run, not how the refusal is worded. → `add-adversarial-cases`

**Proof:** change the prompt on a branch, or plant a failing case: the job starts and turns red (V536). §C4: swap the order, compare with people's grades (V537). §C5: overlap is 0 (V537). §C7: V532. §C8: V511. Recipes:
[`proof-oracles.md`](../../../../snippets/proof-oracles.md) § AI engineering. What clears a hit: [`precedents/ai-engineering.md`](../../../../snippets/precedents/ai-engineering.md).

**Report.** One line per place, opening with its full `path:line` (for a missing set, the feature's model call): class, what could merge unseen, the fix, the proof; `[report-with-fix]` when the proof ran, `[report-flagged]` when a link is open. Then one coverage line for
**every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)` or `blocked (<why>)`. A high row is refuted by someone who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)), or marked `self-verified`.

## Run lane

Only when the user asks, or `/add-ai-feature` or `/add-eval-set` has just built a set and the user agreed to the cost. First say how many cases, which models and which key.

1. Use the project's own framework, set, scorers, baseline and threshold. Never a second harness, another model or another threshold.
2. Run the version in the lockfile, telemetry off, cache off, a key that is not production's, output outside the repository:

   | Framework | Command |
   |---|---|
   | promptfoo | `CI=true PROMPTFOO_DISABLE_TELEMETRY=1 PROMPTFOO_DISABLE_UPDATE=1 node_modules/.bin/promptfoo eval -c <config> --no-cache -o <out>/results.json`. Exit 100 is failed cases, 1 an error |
   | DeepEval | `DEEPEVAL_TELEMETRY_OPT_OUT=1 DEEPEVAL_DISABLE_DOTENV=1 deepeval test run <file>` |
   | Ragas | `RAGAS_DO_NOT_TRACK=true python -m pytest <file>` |
   | Inspect | `inspect eval <task.py> --model <id> --log-dir <out>` |
   | its own | the project's command |

3. A provider error about a parameter is a broken run, not a drop in quality.
4. Compare each metric with the baseline. A case that went from pass to fail, or a metric under its threshold, is a regression.
5. **PASS only when every gated metric holds.** Never write a new baseline from a feature branch; never lower a threshold to pass.

Print: feature, framework and version, set and commit, cases, judge id, exit code; a table `metric · score · baseline · threshold · result`; each regressed case with what went wrong; the verdict.

## Baseline registration

So a later change to the prompt or the model finds this gate, register it once:

```bash
bash .claude/scripts/baseline-capture.sh register --id=eval-<feature> --kind=ai-eval \
  --engine=ai-engineering/eval-run --scope='<prompt, feature and eval globs>' \
  --command='<the run command>' --artifact=<the baseline file> --compare=exit --cadence=pr --no-capture
```

`--compare=exit` leaves the verdict to the harness. `--compare=file` needs a `--tolerance` file and pays for three runs at capture. A lowered baseline must be named in the change's acceptance contract.
