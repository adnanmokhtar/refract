---
description: "Use when a finished align phase caused a regression or was the wrong cut: reverts its commits with git revert and puts its rows back in the queue. Asks first; keeps parked rows and history."
kind: command
pack: align
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /align-rollback <N>

One bad row: revert its commit and update that row. One blocked row: `/align-park`. A phase still running: stop the run.

- `--dry-run`: show it, do nothing. `--cascade`: also roll back later phases that need this one. `--no-confirm`: for scripts only.

**Halt unless** the ledger has rows with `phase: <N>`, the phase has commits, its gate has run, it was not rolled back already, and the tree is clean.

## Steps

1. **Commits.** The range from the phase's log in `ai/align/runs/`, else `git log --grep='align/<N>/'`.
2. **Later phases.** Look in their rows' `idiom_cited`, `evidence` and `scope` for anything phase N made or moved. Found, with no `--cascade`: refuse and show the chain.
3. **Confirm.** Show the rows, commits, files, later phases and effects; wait for `y`.
4. **Revert,** newest first, with `git revert --no-commit <sha>`, then one commit `rollback: phase <N>` (or one per row). **Never `git reset`.** A conflict with later work: `git revert --abort`, halt, a person does it.
5. **Rows, each by its status.** A rollback undoes work, not decisions:

   | Was | Becomes |
   |---|---|
   | `in-progress`, `fixed`, `verified`, `pending-review` | `planned`, with `rollback_at` and `rollback_reason` |
   | `halted` | stays: the blocker was not the commit |
   | `parked` | untouched, `prior_status` and `prior_phase` as they are |
   | `archived-*`, `refuted`, `routed`, the pending ones | untouched |

   Never `detected`: the row is still in the plan.
6. **Files.** This phase's halt files of the rows that moved go to `ai/align/halts/archive/<YYYY-MM-DD>/`; leave `halts/parked/` alone. Remove the phase's line from `gate-history.md`. Add to `ai/align/rollback-history.md`: `<iso> phase <N> rolled back | <commit-range> | reason: <text>`.
7. **Check.** `git diff <base>..HEAD -- <files of the phase>` is empty except for later work you name; every parked row still has its `prior_*` fields; lint, types and tests are green. Anything else: halt and say it.

Print reverts, rows moved and left, where the halts went, the check results, then `Next:` `/align-phase <N>` to run it again, `/align-replan` when the cut was wrong (twice rolled back means it is), `/align-scan` when the code has moved on.
