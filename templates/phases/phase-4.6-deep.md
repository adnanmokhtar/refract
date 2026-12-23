---
phase: 4
sub-phase: "4.6-DEEP"
name: re-anchor-project-blocks
applies-to-modes: [REFINE]
inputs: [.claude/_extracted-idioms.md, .claude/_refine-extract.md, existing managed Project-specific blocks]
outputs: [rewritten Project-specific blocks (managed markers preserved); user blocks untouched]
exit-criteria: every artifact under 70 is re-anchored, or has a LEAVE-DEEP row with its reason
imported-by: templates/phases/phase-4-apply.md
---

# 4.6-DEEP: deepen the project blocks (REFINE)

The first round gave each file five lines of facts. This one puts in the real entities, flows, hot paths and conventions from `.claude/_refine-extract.md`.

1. Take each artifact with a score under 70 in `.claude/_setup-quality.md`. No score yet: run `compute-anchor-density` first. 70 or more is skipped.
2. Run `apply-pack-adaptation` with `mode = REFINE` and `max_subagents` from `--max-subagents` (8). The decisions are in its `references/refine-and-adapters.md` § REFINE: `ANCHOR-DEEP`, `LEAVE-DEEP`, `LEAVE-DEEP-IDEMPOTENT`, `NEW-FILE`, `CHANGE-anchor-with-warn`.
3. It writes only between `<!-- project-specific:start -->` and `<!-- project-specific:end -->`. Bytes outside change: it restores the file and logs `ROLLBACK-MARKER-DRIFT`. Name each such file in the report.
4. It logs under `## REFINE — round two (<YYYY-MM-DD HH:MM>)` in `.claude/_phase-4-6-decisions.md`.

Done when each file under 70 has a row. Nothing left to deepen is a good end: a second `--refine` on the same code changes nothing.
