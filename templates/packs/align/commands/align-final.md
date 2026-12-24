---
description: "Use when every align phase has passed its gate: checks the whole sweep again end to end and reports PASS, PARTIAL or REGRESSION with everything still open. Writes only the report."
kind: command
pack: align
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /align-final

The gate checks one phase; this checks all of them together at HEAD. It changes no row, no code and no oracle.

**Halt unless** every row is `verified`, `archived-*`, `refuted`, `routed`, `parked`, `pending-approval` or `pending-ratification` (list the others, `/align-status`), and every phase has a line in `ai/align/gate-history.md` (`/align-gate <N>`).

- `--re-audit`: run the recorded `detector_cmd` of every row, phase by phase, so a return is tied to the phase that caused it. Returned rows go in the report; `/align-replan --include-drifted` queues them.
- `--re-scan`: also run `/align-scan` and compare. New findings are for the next sweep, not rows written here.
- `--strict`: any mismatch between ledger, git and files fails (default: a warning).

## Run

```bash
RUN=$(mktemp -d "${TMPDIR:-/tmp}/align-final.XXXXXX"); export GIT_OPTIONAL_LOCKS=0
V=$(command -v validate-align-artifacts.sh || echo scripts/validate-align-artifacts.sh)
G=$(find .claude/skills -path '*/find-and-align/scripts/align-sweep-gate.py' 2>/dev/null | head -1)
TM=$(find .claude/skills -name token-map.py -path '*design-token-audit*' 2>/dev/null | head -1)
bash "$V" --all --strict > "$RUN/validate.txt" 2>&1; echo "validator exit $?"
TMPDIR="$RUN" python3 -I "$G" ladder --all --repo=. --base="$FIRST_BASE" --ledger=ai/align/ledger.md ${TM:+--tokens="$TM"} \
  --json > "$RUN/ladder-cumulative.json"; echo "sweep gate exit $? (0 PASS · 1 FAIL · 4 NOT RUN or pending-review)"
```

`FIRST_BASE` is the commit before the first align commit. `@align-ledger-auditor` answers checks 1, 2 and 9; `@align-gate-auditor` answers 3 to 8 over the whole range (per phase with `--re-audit`).

| # | Check | Fails when |
|---|---|---|
| 1 | Ledger complete | a row has an open status; waiting and parked rows are named, never counted as closed |
| 2 | Gap parity | a verified row's `gaps_closed` differs from its evidence lines |
| 3 | Whole diff | structural lines grew; a functional add cites no idiom; a symbol no oracle names |
| 4 | Re-detect zero | a verified row's search hits again; a search that matched no file is NOT RUN, not clean |
| 5 | One way per pattern | one before-value got two after-values anywhere in the sweep, not split by role |
| 6 | Tests, names, ratchet | an align commit holds a test, snapshot, fixture, lint config, baseline or oracle file; fewer tests or assertions than at the start; a name that does not exist; a baseline that grew |
| 7 | Proof at HEAD | EQ with neither a zero difference nor `(static EQ)` and its probe; VC with no person's `approval:` from outside the fix commit; an FN test, or a carve-out's measured test, not green |
| 8 | Mechanical | lint, `tsc --noEmit --incremental false`, build, **full** tests, coverage tolerance or boot |
| 9 | Oracle and owners | an oracle file in the range; an owner's row closed here; a `routed` row with a commit |
| 10 | Re-scan (`--re-scan`) | a fixed place is found again. A new finding is a warning |

## Verdict

- **REGRESSION:** any check failed. Name it, and `/align-rollback <N>` for the phase that caused it.
- **PASS:** every check is PASS, none NOT RUN on rows it applies to, **and nothing is parked or pending**.
- **PARTIAL:** the rest, never printed bare: a permission gate put aside must not look like a file name put aside.

```
PARTIAL: 4 open rows, worst: AL-15 gate (HIGH), parked 34 days
  PARKED, HIGH (1)
    A047  AL-15  <site>  34d  blocker: idiom-missing  SLA: escalated (from parked_sla_from, 24h)  override: "<who, until when>"
  PENDING APPROVAL (1)
    A112  AL-06  nearest-token snap  8d
  PARKED, MEDIUM and LOW (2)
    A051  AL-14  6d
    A091  AL-16  40d  past its unpark date; UNREVIVABLE (no prior_status)
```

Every open row is listed: HIGH first, then medium and low, the pending groups apart, oldest first. A HIGH row past its time makes the title `PARTIAL (escalated)`. A parked row with no `prior_status` or `prior_phase` is `UNREVIVABLE` (`/align-unpark --list-unrevivable`). Routed rows are counted by command; they are the owner's.

## Write and print

`ai/align/final-report-<YYYY-MM-DD>.md`, listed in `ai/index.md`; the user gets its top half:

```markdown
# Alignment final report, <date>
Range <first-base>..<HEAD>, <K> phases, <N> rows: closed <A>, routed <R>, refuted <F>, aged out <O>
## Verdict: <PASS | PARTIAL … | REGRESSION …>
## Phases      | Phase | Theme | Classes | Rows | Verified | Aged out | Parked | Gate | Date |
## Checks      | Check | Result | Detail with a number |
## Impact      lines, tests, coverage before and after; rows by class and by proof class with each approver; rules now at error
## Outstanding parked, pending approval, pending ratification, AL-02 splits, AL-04 docs, new findings
## Next        up to three actions, each a command
```

Suggest: `/align-scan --changed origin/main` on each PR and a full scan in some weeks; a lint rule with a baseline for a class over 50 rows that has none (AL-03); the undeclared idioms, each by its route (`decide-before-change.md` § 10); `/align-unpark <id>` where a blocker cleared.
