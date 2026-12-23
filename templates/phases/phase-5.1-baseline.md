---
phase: 5
sub-phase: "5.1"
name: baseline-and-inventory
applies-to-modes: [all]
inputs: [phase-4-outputs, expected-baseline-file-list, planned-emit-list]
outputs: [missing-baseline-list, inventory-diff-report]
exit-criteria: every required baseline file present (rule A19); inventory diff matches plan
imported-by: templates/phases/phase-5-verify.md
---

# 5.1 Baseline and inventory

- Every file in `phase-4.0-preflight.md` § Required baseline files exists. Missing: run `apply-baseline-sync.sh --apply` once more, then HALT.
- Compare the plan's PRE-FLIGHT INVENTORY with the disk. Planned and missing: retry. On disk and not planned: say why it is there.

# 5.8 Open points

Put these in the final report under "Open questions", word for word:

- each `[INFERRED]`, `[UNKNOWN]`, `[CONFLICT]`, `[unconfirmed]` from Phases 2 and 3;
- each `_UNKNOWN_` left in `ai/`.

They are not faults: only the person can settle them.
