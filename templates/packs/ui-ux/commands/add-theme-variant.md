---
description: "Use when asked to add a theme, a dark mode, a tenant or brand skin, or a market variant to an app that already has several themes. Adds one new theme slot and never edits an existing theme or shared code; checks parity with the active theme, speed, direction and every state. Not for an app with one theme (/art-direct, /redesign)."
kind: command
pack: ui-ux
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /add-theme-variant <name>

Adds one theme beside the existing ones. **Additive, never replace:** only new files in the new slot, plus at most one appended registration line. If the request needs a change in shared code or another theme, halt and say so.

[`theme-specialist`](../agents/theme-specialist.md) builds it and owns the gates. This command frames the work and reports.

**Not this command:** one theme only → `/art-direct` or `/redesign`. Change how all themes look → `/art-direct`. An existing theme fell behind → `theme-specialist` as auditor. Full map: [`ui-sweep.md § The ui-ux command map`](ui-sweep.md).

## Arguments

- `<name>`: the new slot's key. `--name="<label>"`: what people see.
- no flag: a modern token set on the same layout. `--skin`: a lighter token refresh. **Both keep the layout: the result reads "same product, other palette".**
- `--reimagine`: the only mode that gives a new **look**. `/art-direct` finds the direction, `/redesign` re-composes each surface, inside the new slot only.
- `--plan`: write slot structure, token direction and parity list to `.claude/plans/`, create nothing ([`plan-flag.md`](../../../snippets/plan-flag.md)).

When the words ask for something "new", "different" or "bold" and `--reimagine` is absent, say what the default gives and recommend it. Never ship a recolour to someone who asked for a new look.

## Before the first file

Halt when: no user interface in the repo; no multi-theme slot; the name is taken; the working tree is not clean (commit it or use a new worktree; never `git stash`); no page names the tokens and shared components: `.claude/_extracted-idioms.md`, else `codebase-profile.md` or `ai/conventions.md` (`/setup-project --refine`; when the code has no token source, `/polish` first).

Read from the project, never assume: slot folder, token file, how themes are resolved, the server-rendering rule, locales, the speed check it really has.

## Flow

1. **Frame:** mode, checks above, starting commit.
2. **Choose the parity base: the theme the app really serves,** or the one with the most components and styles. The folder called `default` may be a thin fallback, and copying it gives an empty page. Say which one and why.
3. **Inventory** the base, counted: components, icons, states, layouts, style parts, library controls, charts.
4. **Tokens:** colour roles, type scale, spacing, radii, elevation, motion with a reduced form.
5. **Build** the slot. Model A (tokens): define every token shared components read. Model B (components): copy the base's full set, rewrite its internal paths and selectors to the new name, then restyle. Under `--reimagine`, re-compose from the base's **capabilities**; adding sections is allowed, dropping one is not.
6. **Theme what tokens do not reach:**
   - component-library controls (filter bar, date picker, select, toggle) need overrides of their inner classes or variables, scoped to the new theme's selector;
   - charts need their own options changed: series, grid, axis, labels, legend, tooltip, no-data.
   - If either can only be themed in shared code, report `architecture / parity LIMIT` with the file and route it to `/art-direct`. Do not edit it.
7. **Register,** then **run the gates**, then report.

## Gates

`theme-specialist` § Builder has the commands. All must be green, or an honest `SKIPPED`.

- **Additive:** nothing changed outside the slot but the one registration line. Else halt with the path.
- **Architecture:** same structure, the theme loads when selected, server rendering and direction are safe.
- **Parity:** every base item is present, or has a recorded keep, move or drop. Missing: `INCOMPLETE — <item> falls back to default theme`. Parity is of features, not of layout.
- **Perf:** the project's own check (`/perf-audit` when installed) on mobile. None: `SKIPPED (no perf check)`. Never print a figure you did not measure.
- **Visual:** key screens × every locale × mobile and desktop. `ux-reviewer`, not the builder, grades **each** visible component from the picture: `below-bar` until the picture shows otherwise. Filter bar and charts first. Fix the new theme's own styles and grade again, at most 3 rounds. No harness: `SKIPPED (no harness)`. A sign-in wall: `RENDER BLOCKED`, sign in and repeat.
- **`--reimagine` also:** beside the base it wins on hierarchy, modern register, distinctiveness, craft and appeal; the composition differs; it has one named loud move. Nearly the same picture: halt and go bolder.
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
