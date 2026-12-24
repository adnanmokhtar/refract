---
description: "Score the AI knowledge against saved eval cases; --coverage counts guarded units with sink-audit.py, not by hand."
kind: command
pack: learning
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /eval [--case <slug>] [--coverage] [--seed [rules|conventions|failures]]

Checks that a promoted rule really works: gives a reader saved scenarios with only the project's knowledge, and scores the answers against a key. Cases: `ai/evals/cases/<slug>.md` (`guards:`, `## Scenario`, `## Setup`, `## Answer key`; format in `_template.md`). Results: `ai/evals/_scorecard.md`, added to, never rewritten; only this command writes it.

| Mode | Does |
|---|---|
| default | runs every case, writes one run block |
| `--case <slug>` | one case; an unknown slug lists the cases |
| `--coverage` | counts only: no run, no write |
| `--seed [kind]` | writes stubs for knowledge no case guards; never scores them |

No cases (other than the template): `no eval cases yet — run /eval --seed`, then fill in the keys. Never write a passing scorecard from nothing.

## Coverage

```bash
KS="${KS:-.claude/skills}"; [ -f "$KS/memory-hygiene-scan/scripts/sink-audit.py" ] || KS="$HOME/.claude/templates/packs/learning/skills"
python3 -I "$KS/memory-hygiene-scan/scripts/sink-audit.py" . --eval-coverage; echo "exit $?"
# {"cases": n, "case_files": [...], "guards": [...], "units": n, "guarded": n, "unguarded": [...]}
```

Units are the project's own `.claude/rules/*.md` and `ai/patterns/*.md`; one with `pack:` in its frontmatter is not a unit. Managed entries in `ai/conventions.md` are counted by hand, on a separate line marked `by hand`. Coverage is guarded over units, after taking out toothless cases. Exit 2 or no engine: `NOT-RUN`, never a number.

Report in every mode but `--case`:
- **Unguarded**: a unit no case names in `guards:`.
- **Toothless**: a key with no "must include" line; it cannot be scored and guards nothing.
- **Stale**: a case whose `guards:` target is gone; retire it.
- **Uncovered failure**: an entry in `ai/failures/_index.md`, or a correction with `Repeated` 2 or more, that no case guards.

## Run and score

**The answering agent is read-only.** It gets `Read`, `Grep`, `Glob` and nothing that writes or runs commands; where a tool cannot limit it, a throwaway worktree. It gets the scenario and what `## Setup` allows, and is told to answer in text, never to create or edit a file. **It never sees the key.** If it changed the repo all the same: undo only what it wrote, mark the run `VOID`, and fix the dispatch before running again.

One agent per case, together where the tool allows it, else one after another: the scores are the same.

1. `score` = "must include" lines met, over all of them. `PASS` when all are met and no "must not" line is broken, unless the case sets its own limit.
2. Compare with the last run, score first: no earlier run `NEW`; score fell, or PASS became FAIL: `−`, a regression, even when both runs failed; score rose or FAIL became PASS: `+`; else `=`.
3. A case that flips with nothing changed is marked flaky: its key should check facts, not exact words. A setup that shows the key makes the score worthless: retire the case.

## Record

```markdown
### <YYYY-MM-DD> — run <N>  ·  cases: <X>  pass: <Y>  fail: <Z>  coverage: <C>%
| case | guards | score | Δ prev | verdict |
|---|---|---|---|---|
| <slug> | <path or path#section> | 2/3, 0 viol | − | REGRESS |

Unguarded (no case): <n>: <top 3>
Stale (RETIRE): <list>  ·  Toothless: <list>
Failures fed to ai/dynamic/learnings.md: <slugs, or "none">
```

Each FAIL or regression also gets an entry in `ai/dynamic/learnings.md` (`RAW`, `Seen: 1` or one more): what the answer got wrong and which unit it breaks ([`learning-sink.md`](../../../snippets/learning-sink.md)). No other file is written, no product code, and no case file outside `--seed`.

Check: one new block with a row per case; pass + fail = cases run; the engine's `units` and `guarded` stand beside the percentage; one `learnings.md` entry per failure; `git diff ai/evals/cases/` is empty.

## Report

The rows, worst first, the four lists, and the next step: fix the rule that regressed, then `/eval --case <slug>`; `--seed` for the unguarded. `Status: COMPLETE (<n> regressions)`. Nothing runs this by itself; how to wire it is in `ai/evals/README.md`.
