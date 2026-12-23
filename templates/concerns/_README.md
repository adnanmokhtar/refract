# Concerns: one rule file per cross-cutting question

`scripts/gen-review-matrix.py` reads these files to fill [`_review-matrix.md`](../_review-matrix.md), and `scripts/validate-review-model.sh` checks them. The model is in
[`_review-model.md`](../_review-model.md): a **surface** is a folder of `templates/domains/`, an **axis** a pack, a **concern** a file here. No command opens them at run time today.

Each file holds:

1. `concern: C<n>` in the front matter.
2. **A hard rule**, true everywhere.
3. **A row per surface** where it bites, naming the fault. The first cell is a literal key from [`domains/_registry.md`](../domains/_registry.md) or one of the four structural
   surfaces; a made-up name fails the check. A surface where it means nothing sits in the N/A table **with a reason**.
4. **The usual miss** for `server`, `browser`, `mobile`, `cli`, the closed set of [`packs/_project-kind.md`](../packs/_project-kind.md).
5. **Fixes.**

Add rows by severity times the number of empty surfaces, counted from the matrix, not guessed.
