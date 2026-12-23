---
description: "Use to set one real but blocked align finding aside with a reason so its phase can pass the gate; /align-unpark brings it back. Not for false hits, won't-fix decisions or a quick retry."
kind: command
pack: align
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /align-park <id> [reason]

For a finding that is real and cannot be closed now: its idiom does not exist yet, another repo must change first, no reviewer is there, or the team put it off. Not for a hit that is gone (`archived-pre-existing`), nor for "we will never fix this": that is `archived-deprecated`, set by a person with an ADR.

| Flag | Effect |
|---|---|
| `--blocker=<idiom-missing\|cross-repo\|reviewer\|scope\|cadence\|other>` | the kind of blocker |
| `--unpark-after=<date\|event>` | when to look again; `/align-status --stalled` watches it |
| `--no-confirm` | for scripts. A reason is still required, and it does **not** allow a HIGH row |
| `--override-high="<who decided, and until when>"` | the only way to park a HIGH row |

## Refuse, and write nothing

- The row is missing, or not `detected`, `planned`, `in-progress` or `halted`; or its `status` or `phase` cannot be read. No reason is given.
- **A HIGH row** (a permission, tenant or auth gate, or a wrapper bypass that drops one) without `--override-high`. A parked row leaves every alarm: the gate passes over it, its halt file moves, the 24-hour clock looks at halted rows. Say so, and offer: build what is missing (`decide-before-change.md` § 10), or leave it halted, which keeps the clock running.
- **An owner's row** (an old `class: security`, `performance` or quality row): it becomes `routed` to its command.

Warn first when this leaves no open row in the phase (it will pass with nothing aligned), or when the phase already passed its gate.

## Do

Show the row, its halt reason, the park reason and what changes; ask `y/N` unless `--no-confirm`. Then write all of this, or none:

1. The ledger row. `prior_status` and `prior_phase` are the values read now, never a default: without them the row can never come back.

   ```yaml
   status: parked
   prior_status: halted
   prior_phase: 3
   parked_at: <iso>
   parked_reason: <text; for a HIGH row the override text, word for word>
   parked_blocker: idiom-missing
   parked_unpark_after: <date or event>
   parked_sla_from: <halted_at, else detected_at>     # HIGH rows: parking does not restart the clock
   ```

   `phase:` stays.
2. The halt file, if any, to `ai/align/halts/parked/<YYYY-MM-DD>-<id>.md`.
3. `ai/align/park-history.md`: `<iso> A<id> parked | blocker: <category> | reason: <reason>`; for a HIGH row also a `HIGH-PARK` line in `ai/align/_history.md`.

Read the row back. A missing `prior_status` or `prior_phase` means undo it and halt. No source change, no commit.

Print the change of state, reason, blocker, date and archive path, then `/align-gate <N>`, `/align-unpark <id>` and `/align-status --blockers`. `/align-final` cannot say PASS while the row is parked.
