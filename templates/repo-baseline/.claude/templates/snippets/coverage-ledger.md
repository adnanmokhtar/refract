---
artifact: coverage-ledger
purpose: The one contract every scanning command owes its reader — what it LOOKED AT, not only what it found.
imported-by: commands that scan a population and report findings (the whole-repo audit commands of the packs).
---

# Coverage ledger — say what you looked at

`no findings` and `did not look` print the same. A visual sweep once reported every page scanned with no problems and had rendered nothing, with every gate green.

## The contract

Before a command that scans a population prints a verdict, every unit of it lands in exactly one column:

| Column | Meaning | The row must carry |
|---|---|---|
| **Reviewed** | the unit was examined | its findings, or an explicit clean verdict |
| **N/A** | the check has no meaning for this unit | **a reason, always — never a bare `N/A`** |
| **Live, unreviewed** | the check applies and nothing ran | the unit's population, so the gap is sized |
| **Blocked** | examination was attempted and failed | what blocked it |

**Print the arithmetic:** `reviewed 78 · N/A 31 (each with a reason) · live-unreviewed 23 · blocked 0 = 132`, the resolved population.

## Rules

1. **A unit is never silently absent.** Absent means the resolution step has a bug: say so, never shrink the denominator.
2. **`Live, unreviewed` and `Blocked` are never merged into `N/A` or `Reviewed`.** That is how a gap passes for a scoping decision.
3. **A row names a class and a reason, never an example `path:line`,** which reads as a finding. When the request asks for real problems only, the chat carries the arithmetic line and those reasons; clean
   units and verified controls are counts ([`refute-before-report.md`](refute-before-report.md) § 5, request-aware buckets). The full ledger goes to the report file when one is written.

It says what was looked at, not whether it is good: `/align` and `/unify-surfaces` owe it too, with no quality bar. It is no new phase: it comes from the population the command already resolved.
