---
name: module-boundaries
description: Where new code lives and what it may import. Module homes, public surfaces, layer direction, and the CI check that keeps all three true.
kind: ai-pattern
pack: code-quality
---

# Pattern: Module Boundaries and Layer Direction

**Applies when** the code is split into modules, packages or bounded contexts, or has layers. Not for single-folder scripts, actor systems, event-sourced code or a functional core: their boundary is another one, and "not applicable" is the right answer there.

## Where a feature lives

- **Find its home before writing.** A loose file at the root, in `utils/`, `common/` or `misc/` never gets an owner. A new domain gets a planned module, listed in `ai/modules.md`, with a decision record when the boundary is architectural.
- **A public surface.** What `index.ts`, `__init__.py`, the package exports or `mod.rs` lists is a promise; the rest is private. A surface that exports everything promises nothing.
- **The `shared/` test** is not "is it reusable?" but **can you name the concept?** `money`, `time`, `id-generation` get their own module. "Helpers" means nobody decided who owns it. Two callers are not yet a module.

## Layer direction

| Layer | Owns | Never |
|---|---|---|
| Controller, handler | read input, call one service, shape the answer | business decisions, database access |
| Service, use case | the decision | HTTP, query building |
| Repository | queries, mapping to domain types | business rules, work across aggregates |

The breach that really ships is data access from a controller or view, "just this once, for speed"; the second one quotes the first. Folders named `services/` prove nothing: check which way the imports point.

## Enforcement

A boundary no tool checks is broken quietly, because each import looks reasonable in review. Declare the allowed edges, deny the rest, fail CI:

```js
// .dependency-cruiser.cjs
module.exports = { forbidden: [
  { name: 'no-foreign-internals', severity: 'error',
    from: { path: '^src/modules/([^/]+)/' },
    to:   { path: '^src/modules/[^/]+/', pathNot: ['^src/modules/$1/', '^src/modules/[^/]+/index\\.ts$'] } },
]};
```

Elsewhere: `import-linter` (Python), ArchUnit (JVM), `internal/` or `go-arch-lint` (Go), Nx module boundaries, Bazel visibility, crate privacy (Rust), packwerk (Ruby), deptrac (PHP).

Left to review: a pattern the code does not have yet comes with a decision record in `ai/decisions/`.
