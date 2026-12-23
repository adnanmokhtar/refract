---
description: "Make CHANGED code smaller without changing what it does: remove, inline, reuse an existing helper, or drop a comment by renaming. Never adds a symbol; net lines must not grow. Not for a new helper or a structure move (/refactor), a whole project (/optimize) or convention drift (/align)."
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# /simplify [path]

Scope: the staged and unstaged diff, or `[path]`. Ask first before touching someone else's branch. Skip generated code, schemas and fixtures.

## Four moves, and no other

- **remove:** a dead branch, an unused export, a wrapper that does nothing.
- **inline:** a wrapper, factory or strategy with one caller, into that caller.
- **dedupe:** a local copy replaced by the helper that already exists (name its `path:line`).
- **rename-comment-out:** a comment that only repeats the name below it.

A candidate that adds a function, class, type or file is not a simplification: **halt it** and name `/refactor`. Never swap a clear loop for a clever chain, never bring in a library the project does not use, never change a public API.

## Find them

Read `CLAUDE.md`, `ai/conventions.md`, `ai/patterns/`, and the helpers of the same layer. In each changed file look for:

- logic a helper or sibling already has (search first);
- a wrapper or interface with one implementer;
- a condition that is always true or false, a return nothing reaches;
- checks the types already guarantee inside one trust domain;
- an options object every caller fills the same way;
- a catch that throws the same thing again;
- a hand-written `groupBy` or `chunk` where the project already uses one;
- a comment that says what the name says.

Long is not wrong: audit logs, retries for a flaky service and explicit error paths stay.

## Apply, with proof

Search every caller of anything you inline or remove. Then each candidate must pass both, or it is reverted:

1. **Simpler:** the smell is gone at that place, and the whole run has net lines ≤ 0.
2. **Same behaviour, on the touched path:** a test that runs that path is green before **and** after. None: pin it with `test-shield` first. Cannot be pinned: do not apply it, list it `UNVERIFIED`. For a branch you call dead: no test may exercise it, and `dead-code-scan`'s "Before you say unused" list is empty. A dead branch that was a check (money, access, a limit) is a bug: `/quality-fix`.

Green tests and fewer lines on a path no test runs prove nothing. Lint and type check the touched files.

Apply everything that passes; do not offer a menu. The same shape in 3 or more places: one line in `ai/dynamic/learned-patterns.md`.

## Report

```
Applied [1,2] · net lines -18 (removed 22, added 4)
  [1] dedupe  orders.service.ts:42 uses ordersRepo.findByTenant (libs/repos/orders.ts:88) · "lists tenant orders" green before and after
  [2] inline  OrderFactory.create into its one caller · pinned first · green before and after
UNVERIFIED (not applied)
  [3] paginate options, 6 callers, no test, could not be pinned
```

Nothing applied: say so. `/align-gate` (align pack, when installed) runs the same two checks over a finished align phase and writes nothing.
