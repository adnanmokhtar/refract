# Concerns: one rule file per cross-cutting question

Read by `scripts/gen-review-matrix.py`, which fills [`_review-matrix.md`](../_review-matrix.md), and checked by `scripts/validate-review-model.sh`; no command opens them at run time. Words: [`_review-model.md`](../_review-model.md).

- `concern: C<n>` in the front matter; a hard rule that is true everywhere.
- A row per surface where it bites, naming the fault. The first cell is a literal key of [`domains/_registry.md`](../domains/_registry.md) or a structural surface; any other name fails the check. A surface where it means nothing sits under an `N/A` heading **with a reason**.
- The usual miss for `server`, `browser`, `mobile`, `cli` ([`packs/_project-kind.md`](../packs/_project-kind.md)).

Add rows by severity times the number of empty surfaces, counted from the matrix, not guessed.
