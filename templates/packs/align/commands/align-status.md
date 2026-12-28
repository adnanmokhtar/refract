---
description: "Use to see where an align sweep stands: progress per phase, halted and parked rows with their age, rows that are stuck, and any place the ledger and git disagree. Read-only."
kind: command
pack: align
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /align-status

Needs `ai/align/ledger.md` (`/align-scan` makes it). Reads it with `plan.md`, `halts/`, `gate-history.md` and git; opens no source file and changes nothing except one line in `ai/align/status-history.md` (`--no-history` leaves it out).

## Flags

| Flag | Shows |
|---|---|
| `--phase=<N>`, `--class=<list>` | only that phase, those AL classes |
| `--stalled` | only rows past their time |
| `--blockers` | only halted, parked and `pending-review` rows, with age and blocker |
| `--summary` | one line per phase |
| `--json` | the same facts for a script |

`@align-ledger-auditor` compares ledger and git both ways, finds illegal moves and applies the time limits; this page only formats its answer.

**Past its time** is that agent's sixth check, Time. A parked HIGH row counts **from `parked_sla_from`**, never from `parked_at`. Parked rows are printed with their age, never as a bare number.

## Print

```
Align status, <date>   last scan <date>   last gate: phase <N> PASS, <date>   rows <N> in <K> phases
LEDGER DRIFT: <row>: the ledger says <x>, git says <y>          only when there is any; first
Blocked   HIGH rows first, then halted over 24h, then the rest
  ! A047 (AL-15 permission gate, HIGH, heavy, halted 18h)
      Reason: the wrapper is declared, the ability it needs is not
      Do: /add-feature adds the ability, then the row runs again
Phases
  Phase 1 (regressions)   [done]    5/5, gate PASS
  Phase 3 (gates)         [active]  6/10, 2 halted, 2 in progress
  Phase 4 (names)         [pending] 0/8
Classes   AL-11 fixed <F>/<N> · AL-15 fixed <F>/<N> (HIGH <f>/<n>) · …
          not rows: AL-02 <s>, AL-04 <d> · routed: <owner> <n>, …
Stuck     A032 (AL-16, in progress 9d, phase 4)
Totals    fixed <F>/<N> · verified <V> · halted <H> · parked <P> · in progress <I> · detected <D> · archived <A> · lines <net>
Next: <one command>
```

Add a line when one halt reason appears on three rows (close that gap once, `decide-before-change.md` § 10), when the last gate PASS is over 30 days old (`/align-replan`), or when a row is in progress over 14 days (`/align-park` or `/align-rollback <N>`).
