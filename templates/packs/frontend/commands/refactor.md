---
description: "Restructures frontend code without changing what is drawn, the props contract or which side (server or browser) code runs on. Not for a new look (/enhance-ui, /polish) or bundle size (/bundle-perf)."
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
For each moved symbol: does it still run on the same side, server or browser?
- Out of a `"use client"` file into a new one: the new file has no directive, so its hooks and handlers break.
- A helper moved away from its `onMounted`, `browser` or `isPlatformBrowser` guard: it now runs on the server.
- A value lifted out of an effect into the drawing (`Date.now()`, `localStorage`): the two drawings differ.

Not sure: run `ssr-audit` on the touched files. No server drawing: print `hydration boundary: n/a (no SSR)`.

### Dispatch
The verbs come from `refactoring-sweep` (code-quality); without that pack, from the canonical command: print `verb source: canonical command (code-quality pack absent)`.

### Under `/task`
Dispatched with `card=` and `record=`, the run's record goes into `record=` as [`card-run-record.md`](../../../snippets/card-run-record.md) and the canonical command say. This page adds a gate and never a way around the record.
