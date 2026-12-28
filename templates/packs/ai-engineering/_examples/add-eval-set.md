---
name: add-eval-set
description: "Gives a live LLM feature a quality gate: cases, scorers, threshold, baseline and a CI job that can fail. For a feature with no evals or a gate that never turns red. Not for a new feature (/add-ai-feature) or running a set (eval-run)."
kind: command
pack: ai-engineering
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task, Skill]
---
<!-- generated-from: templates/packs/ai-engineering/commands/add-eval-set.md
     Do not hand-edit: edit the source, then validate-pack-consistency.sh --recopy-apply. -->

# /add-eval-set <feature> [--plan]

Give the feature a gate that can stop a bad change. `--plan` prints steps 1 to 3 and writes nothing. Method and example: `ai/patterns/evals.md`.

1. **The harness that is there;** two are both left unrun. None: promptfoo for prompts in config, the project's own test runner for the rest. A closed platform is no choice. Read the feature's past failures too.
2. **What a good answer is,** one line per property, each with the cheapest scorer that can tell: code, then a reference, then a judge model.
3. **The thresholds now,** before any score is seen. A bar chosen after the first run measures nothing.
4. **The cases,** 20 or more, none of them in the prompt, its examples or training data, each expected answer confirmed by a person:
   - about half normal, from real use, with personal data removed. No access to real inputs: ask for them, and mark any made-up case `synthetic`;
   - a quarter hard: empty, very long, another language, contradicting, out of scope;
   - a quarter attacks: text that tries to turn it, a tool it must not run, a question with no answer. Assert the action, not the wording;
   - the failure that led here is case 1.
5. **A judge,** only where nothing cheaper sees it: a scale with an example per grade, reason before grade, both orders, another model than the one graded, a pinned id, and its agreement with some 30 human grades written down. Sampling settings only where that model takes them.
6. **Run it** through `eval-run`, after the user agreed to the cost. Below the bar is a FAIL: fix the feature, or change the bar as a decision with a reason. Commit the baseline with the set's version, prompt version and model id.
7. **Wire CI.** The paths cover prompts, feature code, model ids, retrieval settings, the set and the lockfile; on GitHub filter them inside the job, since a required check whose workflow `paths:` skipped stays Pending ([`ci-platform-semantics.md`](../../../snippets/ci-platform-semantics.md) R3). Tool pinned, telemetry off, a key with a low limit. The job is required (if you cannot set that, say who must). Register it: `eval-run` § Baseline registration.
8. **Prove the gate:** break one case or the prompt, see the job's command exit non-zero, put it back.
9. **Keep it alive:** write where a production failure is filed and who turns it into a case. One line in `ai/dynamic/changelog.md`.

`@ai-feature-reviewer` reads the result.

```
Eval set: <feature>   Harness: <name, version>   Files: <paths>
Cases: <n> (normal <n>, hard <n>, attack <n>), version <x>
| Metric | Scorer | Threshold | First run | Baseline |
CI: <file:line>, starts on <paths>, required <yes | who must set it> · Planted failure: exit <code>
Decided without asking: <list> · Unmet: <list>
Verdict: GATED | UNVERIFIED | INCOMPLETE
```

**GATED:** measured, above every bar, and the planted failure turned it red. **UNVERIFIED:** all is built and the run could not happen here; name why. **INCOMPLETE:** anything else is missing, such as no attack cases, a job that exits 0, or a judge with no pinned id.
