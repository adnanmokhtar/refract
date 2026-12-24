---
description: "Rewrite the migration plan from today's ledger when it no longer fits: new or dropped V1 features, a rolled back phase, wrong order, many unparked rows. Passed phases keep their numbers."
kind: command
pack: migration
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# /migration-replan --reason="<text>" [--re-scan-first] [--include-drifted] [--phases=<N>] [--preserve-passed]

One failed feature is not a reason: `/migration-phase <N> --feature=<id>`.

`--re-scan-first` runs `/migration-scan` first; use it when V1 changed much. `--include-drifted` also re-phases rows whose notes cite an oracle file that changed since the scan; a `done` row goes back to `unverified` only when the change touches its port (a renamed layer, a replaced primitive). `--preserve-passed` is on.

**Halt when** the reason is missing, the ledger or plan is missing, the old plan cannot be archived, or a row would move out of a passed phase.

1. **Archive** the plan to `ai/migration/_plan-archive/plan-<ts>.md`.
2. **Sort the rows.** `phase_passed_at` set: the phase number never changes. `unverified`, `in-progress`, `halted`, `failed`: re-phase. `parked`: left out until `/migration-unpark`. `deprecated`: left out.
3. **Read what went wrong:** rolled back phases in `_history.md`, `ai/failures/`, ADRs that fix an order.
4. **Write `ai/migration/plan.md`** in the shape of [`/migration-plan`](migration-plan.md), with new phases numbered on from the last passed one, plus a "Replan summary" (kept, re-phased, new, deprecated, parked) and "What changed": `| Concern | Previous plan | Replanned |`. No row that is not in the ledger; every path real or `<unmapped>`.
5. Set `phase:` on the rows and add `<ts> | replan | features-re-phased: <M> | reason: <text>` to `_history.md`.
6. Check as `/migration-plan` step 6, and that phase numbers have no hole.

Output: the counts, the archive path, `/migration-phase <next>`.
