---
name: setup-quality-scoring
description: How to read the 0 to 100 score /setup-project --refine gives generated files, and what to do about each plateau verdict. The numbers live in the compute-anchor-density skill.
---

# Pattern: setup-quality-scoring

For reading `.claude/_setup-quality.md`. Tables and limits: `compute-anchor-density` §§ Steps 2 to 7 (`.claude/skills/compute-anchor-density/SKILL.md`). Not for comparing two projects.

| Verdict | Do |
|---|---|
| `NOT-PLATEAU` | another `--refine` may still help |
| `PLATEAU-DEEP` | stop; the files are tied to the code |
| `PLATEAU-WEAK`, `coverage` | the code is there and was not all read: read more of it |
| `PLATEAU-WEAK`, `signal` | the extraction was thin: grow what the listed phases need |
| `PLATEAU-WEAK`, `score` | the signal was used and the files are still generic: fix how they are written |

The three reasons look the same from the score alone and need different actions. "Write more code" is right for `signal` only.

- The specificity part catches a block full of real names whose advice is still "follow the team's patterns".
- No project markers in a file: that is MISSING, a round-one fault, not a low score.
- Rewriting files at 70 or more: churn with no gain.
- A person may accept a sample with a `coverage-accepted:` line. A tool may not.
