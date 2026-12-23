---
name: engineering-principles
description: Where code lives and how it changes
kind: rule
pack: code-quality
severity: must
applies-to: code-quality-track
---

# Engineering principles

Break one only for correctness, or where `ai/conventions.md` or an ADR says so, with a comment.

## Structure and module boundaries

**Applies when**: the project has modules or packages.

- Each feature has a module, chosen before you write, listed in `ai/modules.md`. A new `shared/`, `utils/` or `common/` needs an ADR.
- Reach another module only through its public surface.

## Layered architecture

**Applies when**: the backend has layers.

- Business logic sits in the service layer. Dependencies point one way: controller, service, repository. A linter in CI holds it.

## Feature development

- Search for the concept and extend it. Fork only for a named invariant that differs, with an ADR.
- One source per business fact: written once, where it happens; no reader recomputes it.

## AI-assisted development

- Code you cannot explain does not merge: a non-trivial change carries a change brief (`change-brief` skill).
- An agent's "done" is checked against the diff and the test output; unproved is `UNVERIFIED`.

## Change control

- Find who uses it before you change it. A new write inside a function named like a read: rename it.
- Reversible steps: add, move, remove. A big-bang rewrite needs an ADR.

## Consistency

- A shape the codebase lacks needs an ADR. Two ways for one thing: record one in `ai/conventions.md`.

Placing code: `ai/patterns/module-boundaries.md`. Wiring the checks: `.claude/templates/snippets/engineering-principles-full.md`.
