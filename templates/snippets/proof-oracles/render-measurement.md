# Proof oracles: render measurement (floating surfaces, control rows)

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Production build driven by Playwright (Testing Library for one component), at a named **route-state**: the route plus what shows the defect (dialog open, theme, viewport, locale, the answer the API gave). A clean run is "automated floor clean", never "accessible". Settled questions: [`../precedents/ui.md`](../precedents/ui.md).

## Oracles

- **Render measurement** (V145, V146): on the rendered route × theme, `measure.ts` reports no `floating` surface (all three boundary cues absent against the nearest painted ancestor) and no `same-role`, `size` or `centre` control-row disagreement

## Render measurement (floating surface, control rows)

`ui-design-sweep`'s `scripts/measure.ts` (ui-ux pack; installed at `.claude/skills/ui-design-sweep/scripts/measure.ts`, needs only
`@playwright/test`) measures what no source read can answer: a card's fill can be inherited and its shadow flattened, and a control's
height is padding + line-height + border from three declarations. Thresholds and every exclusion: sections A–E of
`ui-design-sweep/references/measured-from-the-render.md`.

- **Floating surface** (V145): `floatingSurfaces(page, theme)` compares each container's fill with its **nearest painted ancestor**
  (never the page), skips viewport-filling boxes (≥ 95 % of the width and ≥ 90 % of the height) and a container whose fill equals that
  ancestor's (a layout box, not a surface), and reports `floating` when all three cues are absent: no border at ≥ 3:1 against the
  adjacent fill, no elevation cue that survives the render, a surface-pair ratio under 1.2:1. A declared shadow with alpha under 0.05
  is a `review` row, read on the screenshot.
- **Control rows** (V146): `controlRows(page, { steps, controlClass })` calls a row what shares a landmark region, has vertical centres
  within 6 px and a horizontal gap under 64 px. It reports `same-role`, `size` (≥ 2 px apart, unless both heights are declared steps)
  and `centre` (≥ 2 px offset) rows, each with `scale: declared | none`.
- **Navigation**: `sweep(page, routes, opts)` loads the first route and reaches the rest through the app's own history
  (`navigateInApp`) with a route-specific `ready` marker; a route that lands on the login path is `blocked (redirected-to-login)` and is
  never measured.

**Fails first:** the candidate's container or row is in the output before the fix and absent after it, on the same route, in light
**and** dark, at every breakpoint the row renders in. No render harness: both classes are `NOT RUN`, never pass. The module finds
candidates and edits nothing. It has run on a synthetic fixture page only (Playwright 1.63.0, Chromium 153, 2026-10-05): expect false
positives on its first real app, and record each new exclusion in the reference with its measurement.

## Class variants

### V145. Floating surface (1.4.11 boundary): render measurement

- cards, panels, modals, popovers, sticky headers, table row-groups; light and dark; 100 % zoom; a container on a painted ancestor that is not the page
- pass: every container's boundary resolves by a ≥ 3:1 border, an elevation cue that survives the render, or a surface step ≥ 1.2:1 against its nearest painted ancestor, in both themes; the fix uses the project's existing elevation language at the role, never a darker page

### V146. Control-row disagreement: render measurement

- a toolbar, a filter bar, a form row, a search + button pair; every breakpoint; composite controls (tag input, combobox, date picker) measured at the wrapper
- text-entry and action controls compared on one scale; binary (switch, checkbox, radio) and icon-only controls compared within their own class only; across classes, centres only
- pass: one border-box height per class (or a declared step), vertical centres within 1 px, and no control snapped under the 24×24 floor
