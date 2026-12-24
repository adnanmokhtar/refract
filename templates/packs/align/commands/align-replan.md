---
description: "Use when the align plan no longer fits (new findings, a rollback, parked rows that returned, idioms that changed): phases the open rows again and leaves verified ones alone."
kind: command
pack: align
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /align-replan

Halt when `ai/align/ledger.md` or `plan.md` is missing, or a row is `in-progress` (finish or roll back that phase). One failed row is `/align-phase <N> --start-from=<id>`, not a new plan.

| Flag | Effect |
|---|---|
| `--re-scan-first` | run `/align-scan --since=<last scan commit>` first |
| `--include-drifted` | also re-check rows whose oracle or `idiom_cited` changed. A `verified` one returns to `detected` only when that idiom was renamed, removed or changed its signature |
| `--include-parked` | bring parked rows back as `detected`, their reason kept in `notes`. A HIGH row keeps `parked_sla_from`; write the unpark line in `ai/align/_history.md` |
| `--preserve-verified` | default `true`; `false` renumbers phases, never the rows' status |
| `--phases`, `--max-findings-per-phase`, `--strategy` | as in `/align-plan` (default: the old plan's strategy) |

## Steps

1. `@align-ledger-auditor` first. Fix the drift it finds, or write in `notes` why it stands: a plan on a wrong ledger plans fiction. With `--include-drifted`, `@align-evidence-auditor` reads the rows whose citation changed; a REJECT goes back to `detected`.
2. Sort the rows. `verified` and `fixed` keep their phase. `parked`, `archived-*`, `refuted`, `routed` and the pending ones stay out. `detected`, `planned` and `halted` are phased again.
3. Search again for each of those. Gone while the search matched files: `archived-pre-existing`.
4. Read `gate-history.md` and `rollback-history.md`: a phase that failed for its shape (a shared module in three rows) is cut another way.
5. Phase them by `/align-plan` §§ 1 and 2 and write the plan in its format, with sections `Deferred` (parked) and `Archived`. Each re-phased row gets `phase`, `replan_at: <iso>` and `replan_count` plus 1, and becomes `planned`; a halted row stays `halted` until its cause is cleared.
6. `ai/align/_history.md`: `<iso> replan | preserved=<P> rephased=<R> deferred=<D>`.

Check: no verified row moved, no parked row is in a phase, no phase is over the cap.

Print rows preserved, re-phased, aged out, parked and deprecated; phases before and after with theme and size; `Next: /align-phase <N>` or `/align-fast <N>`. Nothing left to phase: `/align-final`. Say when a row has `replan_count` over 3 (park it or give it another class), or over 10 rows are parked (close their blockers first).
