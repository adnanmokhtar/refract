---
description: "Use after /align-scan to turn the align ledger into phases of at most 12 rows, regressions first and new lint rules last. Never adds a row, never changes code."
kind: command
pack: align
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /align-plan

Reads `ai/align/ledger.md` and `ai/align/scan-report.md`; writes `ai/align/plan.md` and each phased row's `phase:`. Halt when either is missing or no row is `detected` (`/align-scan` first). A finding you remember but do not see in the ledger is a new scan, never a row added by hand.

| Flag | Effect |
|---|---|
| `--phases=<N>` | wanted number of phases (default: from the row count) |
| `--max-findings-per-phase=<N>` | default 12 |
| `--strategy=<class\|domain\|mixed>` | default `mixed`: imports, names and ratchets by class, screens by page or feature |
| `--exclude-class=<list>`, `--exclude-tier=<list>` | left at `detected` for a later plan; an old class name is read through `align-detect` § The legacy class map |

## 1. Which rows

Only `detected` rows that align itself closes (the Closer column of `align-detect` § The class ledger). All others keep their status and are listed under `## Not phased`:

- `routed`, `pending-ratification`, `pending-approval` (until a person fills `approval:`), `refuted`, `parked`, `archived-*`;
- AL-02 (no declared winner, no row) and AL-04 (an old doc: a person updates it);
- rows in a package an ADR froze to a date not yet reached.

For each row left, open one or two files of its `scope` to learn its domain (`ai/architecture.md`, `ai/modules.md`), and find its `oracle:` quote again. A quote that is gone is AL-01: halt and scan again. No plannable row at all is a valid plan: the `## Not phased` table and its next steps.

## 2. In what order

Within these, MUST before SHOULD before OPTIONAL, as the scan report ranks them. Skip a step with no rows.

1. **Regressions:** AL-30 (a baseline that grew, a rule loosened), with trivial AL-29. Trivial rows only.
2. **Gates and required props:** AL-15 and AL-28 of that kind, in a phase of their own.
3. **Imports** through the declared wrapper: AL-11, AL-14, AL-22.
4. **Screens,** one page or feature per phase: AL-05, AL-07, AL-12, AL-26 as equal swaps. An approved VC row joins the page it changes.
5. **Copies:** AL-13. 6. **Names and layout:** AL-16 to AL-19.
7. **A declared migration left half done:** AL-32. 8. **Enforcement:** AL-03 and AL-31, last, because a rule turned on before its sites are fixed only grows its baseline.

Then check each phase:

- at most the cap; at most 3 heavy rows, better 1; none in phase 1;
- a row is whole in one phase, and rows with the same rule and before-value share it, so the gate sees every after-value together;
- callers move before the old path is removed or a copy deleted; a rename comes after every row whose evidence is in that file;
- two rows that wait for each other mean the convention contradicts itself: halt, an ADR first.

## 3. Write

`ai/align/plan.md`, replaced on a second run:

```markdown
# Alignment plan

Generated: <date>   Audit: ai/audits/<date>-align.md (rev <commit>)   PROJECT_KIND: <kind>
Strategy: <class|domain|mixed>, cap <N>. Plannable rows: <N> of <M>. Phases: <K>
Oracle: T1 <n>, T2 <n>, T2g <n> (unratified), contested <n>

## The oracle this plan enforces
- <path:line "quote">, one per rule; wrappers: <name → path>

## Phase 1 — <theme>
Goal: <one line>   Classes: <AL ids>   Tiers: <T>/<S>/<H>   Proof: EQ <n>, FN <n>, VC <n>

| ID | AL class | Owner | Tier | Files | Closure verb | Proof class | Evidence count |
|---|---|---|---|---|---|---|---|
| A001 | AL-30 | align | trivial | 1 | replace-with-shared | EQ | 1 |

Exit: the 17 checks of /align-gate. Screen proof: <computed style | compiled CSS | (static EQ) with its probe>
Notes: <why a heavy row is here, or none>

## Not phased
| ID | AL class | Status | Why | Next |
|---|---|---|---|---|
| A031 | AL-06 | pending-approval | nearest token changes pixels | a person fills `approval:`, then /align-replan |

## Total: <N> rows across <K> phases
```

Set `phase: <N>` and `status: planned` on each phased row; an excluded row stays `detected` with `phase: <unassigned>`. Add the plan to `ai/index.md` once. Read both files back: every plannable row is in exactly one phase, no other row has a phase, and every id is in the ledger. No `etc.`, no `...`.

## 4. Print

Phases, rows by tier and by proof class, the largest phase, rows excluded by flags, rows not phased by reason, then `Next: /align-phase 1` or `/align-fast 1`. Say also: a phase of one row that could join its neighbour; a class over 50 rows with no AL-03 row (it will drift back); a `shared_equivalent` no inventory names (`decide-before-change.md` § 10).
