---
description: "Makes CHANGED code smaller without changing what it does: removes, inlines, reuses an existing helper, drops a comment by renaming. Never adds a symbol; net lines must not grow. Not for a new helper or a structure move (/refactor), a whole project (/optimize) or convention drift (/align)."
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# /simplify [path]

Scope: the staged and unstaged diff, or `[path]`. Ask first before touching someone else's branch. Skip generated code, schemas and fixtures.

## Four moves, and no other

- **remove:** a dead branch, an unused export, a wrapper that does nothing, a check the types already guarantee inside one trust domain, a catch that throws the same thing again.
- **inline:** a wrapper, factory, strategy or one-implementer interface with one caller.
- **dedupe:** a local copy replaced by the helper that already exists (search the same layer; name its `path:line`).
- **rename-comment-out:** a comment that only repeats the name below it.

A candidate that adds a function, class, type or file is not a simplification: **halt it** and name `/refactor`. Never swap a clear loop for a clever chain, bring in a library the project does not use, or change a public API. Long is not wrong: audit logs, retries for a flaky service and explicit error paths stay.

## Proof, or it is reverted

Search every caller of anything you inline or remove. Then both:

1. **Simpler:** the smell is gone at that place, and the whole run has net lines ≤ 0.
2. **Same behaviour, on the touched path:** a test that runs that path is green before **and** after. None: pin it with `test-shield` first. Cannot be pinned: do not apply it, list it `UNVERIFIED`. For a branch you call dead: no test may exercise it, and `dead-code-scan`'s "Before you say unused" list is empty. A dead branch that was a check (money, access, a limit) is a bug: `/quality-fix`.

Lint and type check the touched files. Apply everything that passes; do not offer a menu. The same shape in 3 or more places: one line in `ai/dynamic/learned-patterns.md`.

## Report

```
Applied [1,2] · net lines -18 (removed 22, added 4)
  [1] dedupe  orders.service.ts:42 uses ordersRepo.findByTenant (libs/repos/orders.ts:88) · "lists tenant orders" green before and after
  [2] inline  OrderFactory.create into its one caller · pinned first · green before and after
UNVERIFIED (not applied)
  [3] paginate options, 6 callers, no test, could not be pinned
```

Nothing applied: say so.
