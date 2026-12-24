---
phase: 5
name: checklist
artifact: phase-5-checklist
applies-to-modes: [all]
purpose: The Phase 5 checks that no script makes. The rest are in audit-setup.sh, which prints its own.
imported-by: templates/phases/phase-5-verify.md
---

# Phase 5 checklist

Check these by hand after the last audit. A `must` that fails is fixed once and checked again, then it is a **HALT**. A `should` is a line in the report.

| Check | Weight | Modes |
|---|---|---|
| `.env*` and lock files are byte for byte as before the run (N01) | must | all |
| Text a person wrote, outside the managed markers, is unchanged (A04, N02) | must | all |
| Decision records are there word for word (N19) | must | REFRESH, REFINE, UPGRADE |
| A second run with `--dry-run` plans nothing new | must | all |
| Each `MERGE` row of the study was merged INTO the file or has a ledger entry. It was never closed by copying the pack over it | must | all but CREATE |
| Each `Missing` row of the coverage report was installed or has a written reason | must | all but CREATE |
| Each detected or forced signal was applied or has a written reason | must | all |
| `_codebase-scan.md` § 13: each drift changed the rule or is in `ai/dynamic/drift-log.md`. § 14: each stale reference is gone. § 15 proposes changes of structure, not small edits | must | all but CREATE |
| A copied pack file is not shorter than its source (N10) | must | all |
| Every symbol or path a generated file cites is in the extraction (A12) | must | all |
| Rules open with this project's block, and `ai/conventions.md` describes this code, not code in general (N15, N16) | must | all but CREATE |
| Each other tool works with `.claude/` absent (N09) | must | adapters on |
| Telemetry holds no personal data, no secret, no file content, and nothing calls the network (A33) | must | all |
| Agents that design read `ai/failures/_index.md` first (A29) | must | all |
| `_session-digest.md` has 300 lines or fewer, `_convention-cheatsheet.md` 200 or fewer | must | all |
| `ai/_setup-history.md` has one line for this run | should | all |

REFRESH also ran in this order: backup, extract, detect, merge, write, audit (A25). REFINE also has its verdict in `.claude/_setup-quality.md`.
