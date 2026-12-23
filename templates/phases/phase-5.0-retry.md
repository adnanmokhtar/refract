---
phase: 5
sub-phase: "5.0"
name: coverage-and-retry
applies-to-modes: [all]
inputs: [phase-4-outputs, hard-rules]
outputs: [retry-state, halt-or-continue]
exit-criteria: every track's files are there or have a recorded decision, or the run halted after one retry
imported-by: templates/phases/phase-5-verify.md
---

# 5.0 Coverage, one retry

1. Make the report again: `~/.claude/scripts/pack-coverage-scan.sh "$TARGET_REPO" <selected-tracks>`.
2. For each track, every row is installed, or has a decision in the study ledger or in the track's `_essentials.md` under `--minimal`. Count per track. A total for the whole repo hides one empty track behind another.
3. Something is missing: run the copy of `phase-4.2-apply.md` § 4.2.b again for that track only, and go to 1.
4. Still missing: **HALT**. Name the track and the files. Never call it done.
