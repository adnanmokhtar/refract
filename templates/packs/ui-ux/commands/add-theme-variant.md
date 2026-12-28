---
description: "Adds one theme (dark mode, tenant or brand skin, market variant) beside the existing ones, never touching them or shared code, and checks parity, speed and direction. Not for an app with one theme (/art-direct, /redesign)."
kind: command
pack: ui-ux
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /add-theme-variant <name>

**Additive, never replace:** only new files in the new slot, plus at most one appended registration line. If the request needs a change in shared code or another theme, halt and say so.

[`theme-specialist`](../agents/theme-specialist.md) builds it and owns the gates; this command frames the work and reports. Change how all themes look → `/art-direct`. An existing theme fell behind → `theme-specialist` as auditor. Full map: [`ui-sweep.md § The ui-ux command map`](ui-sweep.md).

## Arguments

- `<name>`: the new slot's key. `--name="<label>"`: what people see.
- no flag: a modern token set on the same layout. `--skin`: a lighter token refresh. **Both keep the layout: the result reads "same product, other palette".**
- `--reimagine`: the only mode that gives a new **look**. `/art-direct` finds the direction, `/redesign` re-composes each surface, inside the new slot only.
- `--plan`: write slot structure, token direction and parity list to `.claude/plans/`, create nothing ([`plan-flag.md`](../../../snippets/plan-flag.md)).

When the words ask for something "new", "different" or "bold" and `--reimagine` is absent, say what the default gives and recommend it. Never ship a recolour to someone who asked for a new look.

## Before the first file

Halt when: no user interface in the repo; no multi-theme slot; the name is taken; the working tree is not clean (commit it or use a new worktree; never `git stash`); no page names the tokens and shared components: `.claude/_extracted-idioms.md`, else `codebase-profile.md` or `ai/conventions.md` (`/setup-project --refine`; when the code has no token source, `/polish` first).

## Flow

1. **Choose the parity base: the theme the app really serves,** or the one with the most components and styles. The folder called `default` may be a thin fallback, and copying it gives an empty page. Say which one and why.
2. **Inventory** the base, counted: components, icons, states, layouts, style parts, library controls, charts.
3. **Build** the slot. Model A (tokens): define every token shared components read. Model B (components): copy the base's full set, rewrite its internal paths and selectors to the new name, then restyle. Under `--reimagine`, re-compose from the base's **capabilities**; adding sections is allowed, dropping one is not.
4. **Theme what tokens do not reach:** library controls (filter bar, date picker, select, toggle), by overriding their inner classes under the new theme's selector, and charts, in their own options. If either can only be themed in shared code, report `architecture / parity LIMIT` with the file and route it to `/art-direct`. Do not edit it.
5. **Register,** then **run the gates**, then report.

## Gates

`theme-specialist` § Builder has the table and commands: Additive, Architecture, Parity, Perf, Visual. All green, or an honest `SKIPPED`; never print a figure you did not measure. On top:

- **Visual:** `ux-reviewer`, not the builder, grades **each** visible component from the picture: `below-bar` until the picture shows otherwise. Filter bar and charts first. Fix the new theme's own styles and grade again, at most 3 rounds.
- **`--reimagine`:** beside the base it wins on hierarchy, modern register, distinctiveness, craft and appeal; the composition differs; it has one named loud move. Nearly the same picture: halt and go bolder.
- **Standards gate:** [`standards-gate.md`](../../../snippets/standards-gate.md). Its line goes in the output.

One question may reach the person: keep, move or drop, when a base item has no home. Never drop it in silence.

## Output

```
New theme: dark (display "Dark") · mode: default · parity base: storefront (31 components, resolver selects it)
Additive:     ✓ 9 new files under themes/dark/ + 1 appended line · 0 shared edits
Architecture: ✓ mirrors the base · resolution: list · server rendering ✓ · direction ✓
Parity:       18/18 · 0 missing · 0 still-default (controls and charts checked in the picture)
Perf:         within budget: <measured figures> | SKIPPED (no perf check)
Visual:       3 surfaces × {en, ar} × {mobile, desktop} · contrast AA computed · 14/14 at bar | SKIPPED (no harness)
Standards gate: …
Commits: 3 · Artifacts: .claude/artifacts/add-theme-variant/<iso>/
Not validated: … · Risks: … · Revert: git revert <first>..<last>
```
