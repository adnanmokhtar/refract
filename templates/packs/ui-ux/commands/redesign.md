---
description: "Use when asked to redesign, rethink or rebuild one page, screen or flow whose layout or steps are wrong: diagnoses it, proposes a new structure, waits for approval, then rebuilds it with the app's own tokens and components, keeps every feature and proves it beats the old screen. Not for tidying with the layout kept (/enhance-ui, /polish) or for a new visual identity (/art-direct)."
kind: command
pack: ui-ux
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /redesign <description-or-path>

Throws away the page's layout, keeps the app's visual language and every feature.

**Not this command:** same structure, better finish → `/enhance-ui`. Enforce tokens → `/align`. A page that does not exist → `/add-feature`. Report only → `/design-review`. "Generic" or "dated": run the test in Phase 1; do not ask. Full map: [`ui-sweep.md § The ui-ux command map`](ui-sweep.md).

**Arguments:** `--direction="<seed>"` · `--canvas` (show the proposal as artboards, `design-canvas` with `$SOURCE=system`) · `--from-canvas=<path>` (Phase 4.5) · `--max-refine=<n>` (default 3) · `--yes` (variants refine themselves; **the approval gate stays**) · `--plan` (stop at the proposal, in `.claude/plans/`; [`plan-flag.md`](../../../snippets/plan-flag.md)).

**Halt when:** no user interface; the working tree is not clean (never `git stash`); no page names the tokens and shared components: `.claude/_extracted-idioms.md`, else `codebase-profile.md` or `ai/conventions.md` (`/setup-project --refine`; no token source in the code: `/polish` first).

## Design principles

Diagnose with them, design to them, score with them. The first 13 make the /26 score of `design-score`; the last two decide whether it is a redesign at all.

1. **Structure:** one main job; actions ranked and the rank visible; rare options tucked away; grouped by task, not by data model.
2. **Hierarchy:** the key thing is seen first; one main action.
3. **Layout and rhythm:** the spacing grid and type scale; steady white space; 50 to 75 characters a line.
4. **Effort:** the shortest path, good defaults, related fields together, mistakes undone.
5. **States:** loading (skeleton), empty with a next step, a specific error with recovery, success, zero results, partial, offline.
6. **Consistency:** the same pattern for the same problem.
7. **Access:** contrast AA; never colour alone; focus order and ring; every field labelled and every error spoken; targets 24 px (AA), designed to 44 px (house target).
8. **Small screen first:** reflow, not shrink.
9. **Locale and direction:** the whole layout mirrors; real translated copy.
10. **Motion, built:** hover, press, focus and state changes move with a purpose, with durations from `motion.md § The duration scale`, on `transform` and `opacity`, interruptible, reduced-motion safe.
11. **Modern register:** considered depth, a restrained accent, coherent corners, a confident type scale. Bland fails.
12. **Speed:** no jank, keyed lists, virtual above about 100 rows, heavy parts loaded late.
13. **Words:** verbs on buttons, helpful empty and error text, every string in every locale file.
14. **Beats the previous version,** picture beside picture.
15. **Re-composition, not re-paint:** grouping, order, ranking or archetype changed.

## Phase 1: understand

**The language-or-composition test**, for "generic", "dated", "forgettable". This page is its only source.
- **Q1** Does the complaint also hold on two unrelated screens?
- **Q2** Does the token file carry it? Count: the framework's default palette; the default font with no decision; one radius or none; no elevation; no accent role. Three of five is a yes.
- **Q3** Would a perfect rebuild in today's language still look like this?

Two or more point at the language: **halt, route to `/art-direct`**, which runs this command per surface afterwards. Else go on. Print `language-or-composition: composition (Q1 no · Q2 1/5 · Q3 no)`.

**Then record, before any edit:**
- **The feature list, counted:** every card, chart, table, filter, control, action, panel, state and **icon**, by name.
- **The before picture** in the main size, theme and locale, to `.claude/artifacts/redesign/<iso>/before-*.png`. Behind a sign-in, sign in first (`visual-check`). A sign-in page is `RENDER BLOCKED`: halt. No browser at all: go on and claim nothing visual.

## Phase 3: the system you must speak

`design-system-architect` lists tokens, shared components, locales and directions, and the best screen the team has. Then:
- **The shell stays, so its colours bind the page.** A colour that fights the unchanged sidebar or header is a fault, not a choice. A new palette is app-wide or not at all.
- **Three things tokens do not reach:** component-library controls (override their inner classes), charts (their own options: series, grid, labels, legend, tooltip, no-data), and shared components still in an old style (restyle them in the system and say how many pages change).

## Phase 4: diagnose, propose, build

1. **Diagnose:** what is wrong, by lens, each with `path:line`. The screen's one job; its actions ranked.
2. **Design** (`ux-reviewer` leads structure, flow and words), then attack your own draft on every lens and on parity, and fix it.
3. **Propose:** diagnosis · job · direction and why · layout and order · component for each part · every state · each width · access, locale and direction · **parity map** (old feature → keep, move or drop) · risks. One alternative only when the space forks. Lead with a recommendation.
4. **GATE:** approve, adjust or pick. No code before it. Under `/art-direct` the direction's approval stands in. A canvas approves the look, never a dropped feature.
5. **Build** with system parts only; finish with the `ui-design-sweep` verbs. Motion, register and speed are built now, not later. A missing token or component goes into the system, not inline. Behaviour and data stay the same.

The only other question allowed: **keep, move or drop**, when a feature has no home ([`ask-policy.md`](../../../snippets/ask-policy.md)).

## Phase 4.5: a canvas as the design (`--from-canvas`)

Halt unless all hold: its `MANIFEST.md` says `$SOURCE` `system` (an `independent` one goes to `/art-direct`; never relabel it); its surfaces are the ones asked for; each row of new work is added to the system or asked about, checked against today's tokens. You still owe the diagnosis, the parity map, and the access, locale and width plans. The gate is not repeated.

## Phase 6: prove it from the picture

Every width × theme × locale. Not rendered means not claimed: `SKIPPED (no harness)`.

- **Parity (hard):** a table, `item | present ✓ / MISSING ✗ | where`. Counts match. One missing item is `INCOMPLETE — dropped <item>`. You never drop one yourself; you may move or demote it.
- **Coverage:** every region is in the new look: `coverage: N/N`. A chart in old colours or a table in its old style fails.
- **Every component, one by one,** graded by a separate critic (`ux-reviewer`), never by its builder. Each starts `below-bar` and earns `✓` from the picture: real depth, type on the scale, spacing on the rhythm, colour with a purpose, real hover, focus and disabled looks, not a raw library default, its icon kept. Filter bar first.
- **System:** `design-token-audit`; colours in harmony with the shell, seen with the shell in the frame.
- **Access:** `a11y-quick-check` Lane A with computed contrast; Lane B prints `NOT RUN (human lane)`.
- **Text:** no raw key on screen.
- **Before and after:** hierarchy, modern register, distinctiveness, craft, appeal: `new wins`, `tie` or `OLD wins`, with what changed. No before picture: `SKIPPED (no baseline)`.

**Loop** while a lens you targeted, motion, register, speed, any component, or any before-and-after row falls short: fix it, render, score again, at most `--max-refine` rounds. What remains is printed: `before→after: old still wins on <dimension> — redesign INCOMPLETE`.

A table or dashboard that lacks search, sort, bulk actions or export (`ui-design-sweep` § normalize-surface) is a recommendation for `/add-feature`, not something you add.

Then the standards gate ([`standards-gate.md`](../../../snippets/standards-gate.md)), `ai/status.md`, and a decision or pattern file when others should follow this layout.

## Output

```
Redesign: <surface>
language-or-composition: … · Design system: tokens … · components … · direction …
Diagnosis: <the two or three worst faults, with path:line>
Proposal (approved): <one line>
Built: <files> · parity 14/14 · coverage 6/6 · 0 off-system values
rendered: 3 widths × {light, dark} × ar → a11y Lane A ✓ · Lane B NOT RUN | SKIPPED (no harness)
scorecard: <lens ✓ | Δ + why> · before→after: 5/5 new wins
Standards gate: … · screenshots: .claude/artifacts/redesign/<iso>/
```

**Rollback is git:** one commit per surface; never leave a half-rebuilt page committed. The structure did not change? Then it was not a redesign: say so.
