---
phase: 5
sub-phase: "5.5"
name: setup-quality-score
applies-to-modes: [REFINE]
inputs: [generated-artifacts, .claude/_setup-quality.md previous version]
outputs: [.claude/_setup-quality.md (per-artifact density score: name, path, signal, total)]
exit-criteria: every generated file has a score, and the run has one verdict with its reason
imported-by: templates/phases/phase-5-verify.md
---

# 5.5 Quality score (REFINE)

It answers one question: is another `--refine` worth its cost?

1. Copy the averages of the last `.claude/_setup-quality.md`, if there is one. They are the "prior".
2. Run the skill `compute-anchor-density` (`~/.claude/templates/packs/learning/skills/compute-anchor-density/SKILL.md`) on every generated file. It scores four things from 0 to 25: names, paths, signals used, and how specific the block is.
3. Give its Step 7 the thresholds: the defaults, or the flags the person passed.

   | Flag | Default | Compared with |
   |---|---|---|
   | `--plateau-delta` | 2 | the average score now minus the last one |
   | `--plateau-consumed` | 0.85 | the share of extracted signals the files use |
   | `--plateau-score` | 80 | the average score |

4. Write `.claude/_setup-quality.md`: the run line, the table, the verdict, `## Coverage`. Keep the earlier runs below, newest first.

70 or more is anchored. 85 or more is deep. Both are reported. A low score alone never halts.

## The verdict

Take `verdict`, `reason` and `weak_phases` from the skill's JSON. Never work them out again from the table.

| Verdict | Say | Exit |
|---|---|---|
| `NOT-PLATEAU` | The files still improve. Run `--refine` again when it suits you | 0 |
| `PLATEAU-DEEP` | The setup is anchored. Refine again after the code grows | 0 |
| `PLATEAU-WEAK` | It stopped improving and is still shallow. Then the reason, and the action for that reason | 2 |

First match wins: a hard error exits 1, then `PLATEAU-WEAK` exits 2 whatever the average, then 0.

- Never write "Plateau reached" alone. A reader takes it for good news. Name DEEP or WEAK, and the reason.
- Reason `coverage`: a block rests on a `[SAMPLED: …]` section, so DEEP is not proved. Say which sections, `<seen>/<present> <unit>`. The action is to read more of the code, not to write more of it.
- Reason `signal`: name every weak phase with its action.
- Reason `score`: the writing was poor, not the code. Look at 4.6 and 4.7.
- Low coverage can lower a verdict. It never lifts a score.
- `coverage-accepted: <name>@<iso> — <seen>/<present> <unit> reviewed` lifts the coverage block for those figures only. A person writes it. You never do.

## In the report

```
Refine: average <now> (was <prior>), <n> files: <deep> deep, <anchored> anchored, <shallow> shallow
Verdict: <PLATEAU-DEEP | PLATEAU-WEAK, reason: … | NOT-PLATEAU>
Read in part: <section seen/present unit>
Do next: <the action for the reason, or nothing>
```
