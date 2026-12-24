---
description: "Decide whether migration phase N may close: runs the validator, reads the ledger and audits, answers PASS or REFUSED with each blocker and its fix. Writes only on PASS."
kind: command
pack: migration
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# /migration-gate <N>

Run after `/migration-phase <N>`. There is no pass with remarks: one blocker refuses the phase, and phase N+1 does not start.

## 1. Run the validator

```bash
~/.claude/scripts/validate-migration-artifacts.sh --phase=<N> --strict
```

Its exit code is the verdict. Without the script, check every row of the table by hand and say so.

## 2. Read what it cannot judge

`ai/migration/plan.md` § phase N, the ledger, the phase summary, each audit, each cited ADR.

| Every tier | Standard adds | Heavy adds |
|---|---|---|
| `status` is `done`; an `intentional_break:` on it names an ADR file that says Accepted | contract with Inputs, Outputs, Known V1 bugs | all 9 contract sections |
| `gaps_in` and `gaps_closed` present and equal | short plan | full plan |
| the row's fields for its status are filled | 10 or more parity cases, `parity_test: passing` | 30 or more, or record and replay |
| audit exists with a real `auditor_agent_id` (or `rule-only-mode/<tool>/<UTC>`), lists each axis, no `...`, `etc.`, `N+`, `and so on`, `deferred to port-phase parity`, `by audit-by-inspection` | `tolerance.yaml` covers those outputs | perf decisions, each applied one measured |
| every `path:line` resolves; mapping doc present | | rollback runbook |

- `halted` and `failed` rows block at every tier: fix, park, or accept an ADR.
- No `tier:` means trivial. If such a row has a known P0, another repo, a contract break or a data write, refuse and ask for `tier: heavy`; do not raise it silently.
- Name the tier in each refusal ("F012 (tier: standard) has no contract"), and never refuse a trivial row for a heavy artifact.
- A parity suite that skipped because V1 is absent is NOT-RUN, not passing.

## 3. Report

```markdown
# Phase <N> gate report: <date>
Validator: PASS | FAIL · Features: <Y>

| ID | Feature | tier | status | gaps in/closed | parity | contract | plan | cases | tolerance | perf | runbook | audit | ADR | Verdict |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|

## Blocking issues
- F004: status halted, gaps 6 in and 5 closed, runbook missing. Give the open gap a phase, an ADR or a park, then `/find-and-fix F004`.

## Verdict
**PASS** | **REFUSED**: <n> blocking issues
```

**On PASS only:** append to `ai/migration/_history.md` the line `<YYYY-MM-DD> | phase <N> | passed | <Y> features | duration: <X> days`, and stamp `phase_passed_at` on each row. **On REFUSED write nothing.**

A pass after more than two refusals, or many ADRs in one domain, is worth a line to the user.

Next: `/migration-phase <N+1>`, or the fix named per blocker and this gate again; `/migration-rollback <N>` when the phase must be undone.
