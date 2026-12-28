---
purpose: Universal `--plan` handoff flag — one canonical definition every command links to instead of restating Phase 3.5. Keeps simple-surface commands simple while honouring the universal-flag contract.
imported-by: every operational command (optimize / refactor / audit / add-feature / fix-bug / migrate / polish / align / …).
---

# `--plan` — universal handoff flag

Opt-in. Without it a command runs as its own page says. With it the command writes a plan another tool or person can build from, and changes no code.

## Behaviour when `--plan` is set

1. **Read only** (Phases 1 to 3). Two kinds of write are allowed: the study's notes (`ai/runs/<run-id>/brief.md`, `study.md`) in `/add-feature` and `/fix-bug`,
   and a decision card's pick in its store. The brief is approved **before** the plan is written: `--plan` is no way around it.
   `/fix-bug --plan` also diagnoses, without a fix; `/add-feature --plan` on its full path runs through P5 and writes `ai/runs/<run-id>/plan.md`.
2. **Write the full plan** (`templates/canonical-command-template.md` § "Phase 3.5 — Handoff"). It stands alone wherever it is executed:
   - `## Context` embeds the approved brief with its answers, the study's notes and each picked decision card.
   - A decision card ([`decide-before-change.md`](decide-before-change.md) § 8) is shown before the plan is written. `## Steps` and `## Outputs` cover only the
     picked option. An unanswered card, and the work it holds, is never a Step or an Output: a `## Known unknowns` row reading `Decide first:`, which
     `/execute-plan` does not build.
   - `## Outputs` list the feature record (`ai/features/<YYYY-MM-DD>-<slug>/`, its `_index.md` line) and, when a rule changes, `ai/business-rules.md` and
     `ai/business-rules-history.md`. The last Step hands them back to the command:
     - **`/add-feature` full path:** P6's last two steps (`risk-tier.py --run=<run-id> --diff --write`, the P6b docs), then `phase: P6 done` in `run.json`, then
       `/add-feature --resume=<run-id>` for P7 to P12.
     - **`/fix-bug`:** the failing test; its red run through `.claude/hooks/test-lane.sh record '<cmd>'`; `acceptance.json`, locked
       (`.claude/scripts/lock-acceptance.sh <run-id>`); the fix; the green run recorded; then `/fix-bug --resume=<run-id>`.
3. **Save** to `.claude/plans/<command>-<short-slug>-<YYYYMMDD-HHmm>.md`, compute the Plan ID, print path, ID and one line.
4. **Exit before Phase 4.** No code, no `ai/status.md`, no changelog.

Then `/execute-plan <file>` builds it without studying or asking again (its sub-agents default to Sonnet; `<command> --from-plan <file>` is the adapters' spelling), and
`/verify-plan <file>` audits the drift.

## Spelling / aliases

`--plan-only` and `--plan` are the same everywhere. An audit's own ranked plan (`ai/audit/plan.md`) is not the eight-header file, and `/execute-plan` rejects it: under
`--plan` an audit command also writes the one in `.claude/plans/`.

## Where it is real today (this repo's global set)

A command that has no Phase 3.5 body (writes the file, exits before Generate) must not advertise the flag: it would parse, branch nowhere and implement anyway.

- **Implemented:** `/align`, `/optimize`, `/polish`, `/refactor`, `/audit`, `/delegate` (the brief is the plan).
- **Pending:** `/roadmap`, `/unify-surfaces`, `/upgrade-dep`, `/task`, `/merge-to`, `/scaffold-project`, `/setup-project-adapters`, `/setup-project`. None advertises it; the
  write-nothing preview is `--dry-run` on `/upgrade-dep` and `/merge-to`, `--diff` on `/setup-project`.
- **Exempt:** `/do`, `/refine-prompt`, `/setup-project-health`.
