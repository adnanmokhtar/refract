---
description: "Use when the blocker of a parked align finding has cleared: puts the row back in the exact status and phase it had, or changes nothing. The pair of /align-park."
kind: command
pack: align
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /align-unpark <id> [reason]

`--list-unrevivable`: restore nothing; list every parked row with no `prior_status` or `prior_phase`. A person writes those once per row; no command guesses them.

**Halt and write nothing unless** the row is `parked`; `prior_status` is `detected`, `planned`, `in-progress` or `halted`; and `prior_phase` is a phase in `ai/align/plan.md` (gone: `/align-replan`). Never fall back to `detected`: that throws away the phase, the verb and any approval.

Check that the blocker has really cleared; else the row halts again on the same thing. Show `parked → <prior_status>, phase <prior_phase>` and confirm. Then write together, or undo all:

1. The row: `status: <prior_status>`, `phase: <prior_phase>`, `unparked_at`, `unparked_reason` (required); remove the `parked_*` and `prior_*` fields.
2. The park record, kept: the `halts/parked/` file stays, with the removed fields added to it.
3. `ai/align/_history.md` (create it if missing): `<iso> unpark <id> → <prior_status> | reason: <text>`. Without this line a later `fixed` is an illegal move.

Print the id, the change, the phase, the days parked and the archive path. For a HIGH row give its age from `parked_sla_from`, and keep that field: the clock does not restart. `/align-gate <N>` blocks on the row again. A row parked twice for one reason needs its idiom declared (`/setup-project --refine`), not a third try.
