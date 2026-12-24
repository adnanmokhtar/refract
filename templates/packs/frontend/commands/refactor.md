---
description: "Frontend-targeted refactor: preserves render output, props contracts, and hydration safety. Behaviour-preserving only; uses refactoring-sweep verbs."
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task, Skill]
---

# /refactor [<scope>]

The procedure is [`commands/refactor.md`](../../../../commands/refactor.md). This page adds the two things a user interface needs.

### 1. No test does not mean no gate
| The touched files have | Evidence | Print |
|---|---|---|
| a snapshot, story or accessibility suite | it passes and was **not** re-recorded | `render parity: verified (<suite>)` |
| a dev server only | `visual-check` before and after | `render parity: verified (visual-check, N routes)` |
| neither | none | `render parity: unverified` |

A re-recorded snapshot proves nothing, unless its diff is only spaces or attribute order. `unverified` is an honest result; saying behaviour was kept with no evidence is not.

### 2. Moved code can change sides
Where a component is drawn, server or browser, is part of its behaviour. For each moved symbol: does it still run on the same side?
- Out of a `"use client"` file into a new one: the new file has no directive, so its hooks and handlers break.
- A helper moved away from its `onMounted`, `browser` or `isPlatformBrowser` guard: it now runs on the server.
- A value lifted out of an effect into the drawing (`Date.now()`, `localStorage`): the two drawings differ.

Not sure: run `ssr-audit` on the touched files. No server drawing: print `hydration boundary: n/a (no SSR)`.

### Dispatch
The verbs come from `refactoring-sweep` (code-quality); without that pack, from the canonical command: print `verb source: canonical command (code-quality pack absent)`.

### When NOT
A new look: `/enhance-ui` (ui-ux) or `/polish`. Bundle size: `/bundle-perf` (performance) or `/optimize`. Name one that is installed.

### Under `/task`
Dispatched with `card=` and `record=`, the run's record goes into `record=` as [`card-run-record.md`](../../../snippets/card-run-record.md) and the canonical command say. This page adds a gate and never a way around the record.
