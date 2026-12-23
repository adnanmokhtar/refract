---
name: module-boundaries
description: Where new code lives and what it may import. Module homes, public surfaces, layer direction, and the CI check that keeps all three true.
kind: ai-pattern
pack: code-quality
---

# Pattern: Module Boundaries and Layer Direction

Read this when you place code: a new feature, an extracted module, an import that crosses a boundary, or "does this belong in `shared/`?".

**Applies when** the code is split into modules, packages or bounded contexts, or has layers (controller, service, repository). Not for single-folder scripts, flat layouts, actor systems, event-sourced code or a functional core: their boundary is another one, and "not applicable" is the right answer there.

## Where a feature lives

- **Find its home before writing.** A loose file at the root, in `utils/`, `common/` or `misc/` never gets an owner. A new domain gets a planned module, listed in `ai/modules.md`, with a decision record when the boundary is architectural.
- **One way in.** One module, one route group. One place to read it, one place to remove it.
- **A public surface.** What `index.ts`, `__init__.py`, the package exports or `mod.rs` lists is a promise. The rest is private. Importing another module's internals breaks on the day they change. A surface that exports everything promises nothing.

### The `shared/` test

"Is it reusable?" is the wrong question: almost everything is. Ask: **can you name the concept?** `money`, `time`, `id-generation` are real and get their own module. "Helpers" means nobody decided who owns it.

A module exists so one owner can change something safely. Two callers are not yet a module.

## Layer direction

Dependencies point one way, whatever the layers are called. That is what lets you swap the transport, the ORM or the database without touching the rest.

| Layer | Owns | Never |
|---|---|---|
| Controller, handler | read input, call one service, shape the answer | business decisions, database access |
| Service, use case | the decision | HTTP, query building |
| Repository | queries, mapping to domain types | business rules, work across aggregates |

The breach that really ships is data access from a controller or view, "just this once, for speed". The second one quotes the first.

Folders named `services/` prove nothing. Check which way the imports point.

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

Same idea elsewhere: `import-linter` (Python), ArchUnit (JVM), `internal/` or `go-arch-lint` (Go), Nx module boundaries, Bazel visibility, crate privacy (Rust), packwerk (Ruby), deptrac (PHP).

Left to review: a pattern the code does not have yet comes with a decision record in `ai/decisions/`.

## Related

`engineering-principles.md` (the short rules) · `architectural-diagnosis` (finds the breaches) · `@refactorer` (`move-to-module`, once someone chose the boundary).
