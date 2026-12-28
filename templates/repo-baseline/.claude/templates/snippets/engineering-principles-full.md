---
purpose: The reasons and enforcement behind the engineering principles. Read when setting up the boundary checks or arguing an exception.
---

# Engineering principles, in full

What `.claude/rules/engineering-principles.md` leaves out.

## When a rule may be broken

The rule does not fit the case, a more important one conflicts (consistency against correctness: correctness), or `ai/conventions.md` or an ADR documents the exception. A one-line comment names which of
the three; an undocumented break looks like an accident. A section whose **Applies when** the project does not meet is marked "Not applicable" by Phase 4.6 (`apply-pack-adaptation`), which also ties the
rest to the project's real modules and base classes: never force layers onto actor-model, event-sourced, functional-core or single-script code.

## Judging the cases

- **A shared bucket** is legitimate when you can name its concept (`id-generation`, `money`, `result-types`: then it is its own module), not when it is only "helpers".
- **Extend or fork:** fork when a rule must change for one case and must not for the other. If you cannot name that rule, it is a duplicate. The fork's ADR names it.
- **One source per business fact** (ARCH-12): a reader that computes a status, marker, balance or flag alone makes the guard and the screens disagree.
- **A bypass of the layers "just this once"**: the second one cites the first.
- **Change brief:** What / Why this shape / Edge cases / Blast radius / Verified by, in the commit or PR body, made and checked by the `change-brief` skill (sent by `/pre-commit` and `/review-changes`).
  One that paraphrases the diff, cites nothing or says "should work" fails.
- **An agent's "done"** with no artifact behind it stays `UNVERIFIED`, never upgraded to a pass.
- **A change that affects the whole system** needs more review, not less, and an ADR.
- **Two ways for one thing:** keep one (usually the newer or the more extended), record it in `ai/conventions.md`, migrate the other.

Layers, ownership and placement: `ai/patterns/module-boundaries.md`. AI-made changes: `ai/patterns/ai-assisted-change.md`.

## Enforcement

- **Boundaries:** a linter fails CI on imports across layers or into a module's internals: `ai/patterns/module-boundaries.md § Enforcement`.
- **New shapes:** a reviewer rejects a pattern the codebase lacks, or a new `utils/` or `shared/` bucket, with no ADR. No automated check exists for either: review is the only one.
- **Drift:** `/setup-project-health` compares `ai/conventions.md` with the working tree.
