---
description: "Use to run one align phase unattended after /align-scan and /align-plan: rows that share no file are fixed in parallel, checked together after every wave, then gated. /align-phase is the step-by-step form."
kind: command
pack: align
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /align-fast <N>

[`/align-phase`](align-phase.md) and [`/align-gate`](align-gate.md) in one run. Same rows, proofs, halts and limits; only the waiting goes. `/align-phase` § 1 and § 2 hold here: a dirty tree or a red start halts before any row, because parallel edits on top of either cannot be told apart.

| Flag | Effect |
|---|---|
| `--max-parallel=<N>` | default 5 trivial, 3 standard; heavy rows always one at a time |
| `--scope=<path>` | only rows whose `scope` is inside it; the others keep their status |
| `--exclude-tier=<list>` | leave a tier for `/align-phase <N> --start-from=<id>` |
| `--re-audit` | search again for every `verified` row too; one that is back becomes `halted` (`false-verified-or-drift`) and is fixed in this run |
| `--dry-run` | re-check and report, no edit |
| `--gate-strict` | the default, kept for scripts |
| `--allow-main` | run on `main` or `master` |

## Steps

1. **Start** as `/align-phase` § 1. Skip `verified` rows.
2. **Waves.** A wave is rows with disjoint `scope`: no shared file, none inside another row's folder. The rest wait. A row with an empty `scope` runs alone. Heavy rows run one at a time and stop at `pending-review`.
3. **In a wave** each row is one helper running `find-and-align`. **Helpers edit and verify; they never commit and never write the ledger.** Each returns its file list and its record fields. This command is the only one that commits, in ledger order: check the changed files are inside the row's `scope` (a file outside halts the row), stage exactly those and the row's ledger update, commit `align/<N>/<id>: …`.
   With no helpers, `~/.claude/scripts/align-parallel.sh` gives the same guarantee (`--isolation=worktree`, the default, or `--isolation=serial`).
4. **Sweep gate after each wave,** over the run so far, `W` being the wave:

   ```bash
   G=$(find .claude/skills -path '*/find-and-align/scripts/align-sweep-gate.py' 2>/dev/null | head -1)
   for c in consistency scope lock-paths names ratchet; do
     GIT_OPTIONAL_LOCKS=0 TMPDIR="$RUN" python3 -I "$G" "$c" --repo=. --base="$PHASE_BASE" --ledger=ai/align/ledger.md --json > "$RUN/sweep-w$W-$c.json"
     echo "wave $W $c exit $? (0 PASS · 1 FAIL · 4 NOT RUN)"; done
   ```

   A FAIL reverts the rows it names, newest first, halts them with that line, and the next wave starts.
5. **Gate:** `/align-gate <N>`. A refusal leaves the phase open and is repeated in full. Clear the halts, then `/align-gate <N>`, or this command again for a full pass.

A halt stops only its row. No row is left `in-progress`. The log is `ai/align/runs/<YYYY-MM-DD-HHMMSS>-phase-<N>.log`, listed in `ai/index.md`.

## Print

The summary of `/align-phase` § 4, opened by `Align fast, phase <N>: PASS | PARTIAL | FAIL`, plus one line per wave (`Wave 2: 4 rows, consistency FAIL '18px' → 2 values: A031 reverted, halted`), the gate's verdict and the time it took. `Next:` is `/align-fast <N+1>` after a PASS, `/align-final` after the last phase, `/align-status` after a refusal.

Say so when one row has halted in several runs (`/refactor` may own it), when every row waited for the same files (the scan's scopes are too wide), or when `consistency` failed twice on one value (a person chooses it).
