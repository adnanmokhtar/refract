---
artifact: critical-execution-rules
purpose: Seven rules that win over anything else in /setup-project. Read before any phase.
imported-by: commands/setup-project.md (orchestrator), before the phase imports.
---

# Critical execution rules

They win over every phase file. The order of the run is in [`setup-project.md`](../commands/setup-project.md) § STEP ZERO.

### Rule 1: never conclude "no work to do" from the prompt alone

All four must be zero:

1. **New intent**: Phase 3.1 finds nothing in the prompt that the repo lacks.
2. **Missing files**: Phase 2.6 finds no gap in the tracks this repo needs, the baseline, or an enabled tool.
3. **Drift**: no convention that the code left behind.
4. **Pack files absent from the repo**: every file in the folders of each selected pack and signal is installed, or its row is settled in this run.

The pack's **folder** decides what the pack holds. Its `_essentials.md` and `_topics.md` can be out of date, and so can last run's report: a
"skip" decided for one file says nothing about a file added since. Print the four numbers.

### Rule 2: look for gaps after the profile, not before

In ENHANCE and REFRESH the gap check is Phase 2.6, after Phases 2 and 2.5. It counts only tracks the code needs plus the five that are always on.
A track with no signal is `n/a`, never a gap. Any gap is work, even when the prompt adds nothing.

### Rule 3: a script or `cp` copies pack files

Never type a pack file out with the Write tool: files get skipped and shortened that way.

### Rule 4: every enabled tool works with no `.claude/` present

Native files in the tool's own folders, for rules, commands, agents, skills and hooks. What each tool must have:
[`setup-project-adapters.md`](../commands/setup-project-adapters.md) § Per-adapter minimum output.

### Rule 5: a shortfall is retried, then stops the run

Phase 5 counts files against what was expected. Short: run that copy or sync again. Still short: stop and name the files. Never report a partial
setup as done.

### Rule 6: REFRESH writes nothing before Phase 0

1. **A backup exists** and is not empty. If it failed, stop: without it there is no way back. `--no-backup` needs the person's yes in the plan.
2. **What the old setup knows is extracted** into `.claude/_refresh-extract.md`: every decision, correction, business term and custom rule.
   Fill the file the preflight made; make no second one and do not delete it. Phases 2 and 4 read it, and Phase 5 checks nothing in it was lost.

### Rule 7: project facts are written once, and every file leads to them

Phase 4.6 always runs; most files stay as shipped. Which do not: [`rule-7-phase-4-6-file-adaptation.md`](rule-7-phase-4-6-file-adaptation.md), opened at Phase 4.6 only.
