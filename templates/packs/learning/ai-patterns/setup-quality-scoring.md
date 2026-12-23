---
name: setup-quality-scoring
description: How to read the 0 to 100 score /setup-project --refine gives generated files, and what to do about each plateau verdict. The numbers live in the compute-anchor-density skill.
---

# Pattern: setup-quality-scoring

> **Hard rule:** a score counts only citations that resolve in the extraction or on disk, and a plateau is always named `PLATEAU-DEEP`, `PLATEAU-WEAK` or `NOT-PLATEAU`.

Tables and limits are in `compute-anchor-density` §§ Steps 2 to 7 (`.claude/skills/compute-anchor-density/SKILL.md`). They are not repeated here.

**Use it** to read `.claude/_setup-quality.md`, or to judge a generated file by hand. **Not** to compare two projects, and not for a file without the project markers: that is MISSING, a round-one fault.

## What the four parts ask (25 points each)

| Part | Question |
|---|---|
| Name density | Does the block name this project's own classes, tables and endpoints? |
| Path density | Does it say which file to open? |
| Signal density | Does it use what the deep extraction found (invariants, flows, hot paths, failures)? |
| Specificity | Does each instruction point at something here, or would it fit any project? |

The last one catches a block full of real names whose advice is still "follow the team's patterns".

## What each verdict means

| Verdict | Do |
|---|---|
| `NOT-PLATEAU` | another `--refine` may still help |
| `PLATEAU-DEEP` | stop; the files are tied to the code |
| `PLATEAU-WEAK`, `coverage` | the code is there and was not all read: read more of it |
| `PLATEAU-WEAK`, `signal` | the extraction was thin: grow what the listed phases need |
| `PLATEAU-WEAK`, `score` | the signal was used and the files are still generic: fix how they are written |

The three reasons look the same from the score alone and need different actions. "Write more code" is right for `signal` only.

## Example

```
.claude/rules/<name>.md   42 → 88   DEEP      7 names, 5 paths, 4 signals, 9 of 10 instructions grounded
.claude/agents/<name>.md  61 → 61   SHALLOW   no deep signal for its topic (LEAVE-DEEP)
Run: average 81 (+1), 92% of signals used, § Conventions read 10 of 412 files → PLATEAU-WEAK, reason: coverage
```

## Traps

- Names copied from another project: each is checked against the extraction and costs 5 points.
- Rewriting files at 70 or more: churn with no gain.
- A person may accept a sample with a `coverage-accepted:` line. A tool may not.
