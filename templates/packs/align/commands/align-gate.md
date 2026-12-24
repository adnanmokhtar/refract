---
description: "Use when an align phase is finished and must be allowed to advance: runs the 17 exit checks and returns PASS, REFUSE or REFUSE-HARD with the next step for each failure. Writes only on PASS."
kind: command
pack: align
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /align-gate <N>

May phase N advance? The gate fixes nothing. A check that could not run is a failure.

Run it after `/align-phase <N>` (`/align-fast` runs it itself), before the phase's PR merges, and again after a halt was parked or cleared.

## 1. Before

Halt with the reason unless: `ai/align/plan.md` has phase N; the ledger has rows with `phase: <N>`; `git rev-list --grep='align/<N>/' HEAD --max-count=1` finds a commit; `git status --porcelain` is empty (commit first, or use a fresh worktree; never `git stash`); both scripts exist. `BASE` is the ledger's `phase_base` when the phase was resumed, else the commit before its first.

## 2. Run

```bash
V=$(command -v validate-align-artifacts.sh || echo scripts/validate-align-artifacts.sh)
G=$(find .claude/skills -path '*/find-and-align/scripts/align-sweep-gate.py' 2>/dev/null | head -1)
TM=$(find .claude/skills -name token-map.py -path '*design-token-audit*' 2>/dev/null | head -1)
RUN=$(mktemp -d "${TMPDIR:-/tmp}/align-gate.XXXXXX"); export GIT_OPTIONAL_LOCKS=0
bash "$V" --phase="$N" --phase-base="$BASE" --strict > "$RUN/validate.txt" 2>&1; echo "validator exit $?"
TMPDIR="$RUN" python3 -I "$G" ladder --all --repo=. --base="$BASE" --ledger=ai/align/ledger.md ${TM:+--tokens="$TM"} \
  --json > "$RUN/ladder.json"; echo "sweep gate exit $? (0 PASS · 1 FAIL · 4 NOT RUN or pending-review)"
```

Then `@align-idiom-auditor` on each row whose verb adds lines, and `@align-gate-auditor` with both outputs, those verdicts and `BASE`. **The 17 checks and the verdict rules are in `.claude/agents/align-gate-auditor.md`**; with no agents, apply that table yourself.

Without the ui-ux pack check 10 cannot run: EQ token rows then refuse. When check 1 fails, `@align-ledger-auditor` says whether only this phase is wrong.

## 3. Verdict

- **PASS** (17 green, or a SKIP with nothing to check): append the returned line as it is to `ai/align/gate-history.md`, `<iso> gate phase <N> PASS <base>..<HEAD> checks=17/17`; move `fixed` rows, and heavy rows with a `reviewer_approval`, to `verified`; add the history file to `ai/index.md` once.
- **REFUSE:** write nothing. Print every failed check with its row and command.
- **REFUSE-HARD:** any two of checks 5, 6, 7, 8, 14 failed: write nothing, advise `/align-rollback <N>`.

## 4. Print

```
Align gate: phase <N>, <theme>: <PASS | REFUSE | REFUSE-HARD>
Rows: <T> total (fixed, routed, pending, archived, parked, halted)   Range: <base>..<HEAD>
 1 … 17, one line each: PASS, FAIL or SKIP, with a number, a path or an exit code
Next: <command> <id>, one line per failure; on PASS /align-phase <N+1>, or /align-final after the last phase
```

A red caused by an environment, a timeout or a flaky test is still red: fix it and run again. The same check failing in two phases is a cause worth naming: 3 or 4, fixes keep adding abstractions; 5, the scan's `scope` is too narrow; 7, a person must choose the value; 13, near tokens are being called equal.
