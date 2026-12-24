---
name: ui-design-sweep
description: "Use when applying a UI finish or closing design findings one by one: tokens, shared components, hierarchy, type scale, spacing, missing empty, loading and error states, contrast, focus ring, icons, motion, tap targets, button placement. 19 named fixes, each with its trigger, steps and proof. The engine of /polish, /ui-sweep, /enhance-ui and /align-recheck; it repaints, it never recomposes."
kind: skill
pack: ui-ux
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# Skill: ui-design-sweep

A **closed list of 19 verbs over 16 axes**. Each is one small fix that leaves behaviour as it was.

**Not here:** a new page (`/add-feature`); broken behaviour (`/fix-bug`); enforcing a token that exists (`/align`); responsive or dark-mode drift (`/enhance-ui`); **moving** things (`/redesign`); a new visual language (`/art-direct`). Route it, never force a verb.

## Needs

- `PROJECT_KIND` `frontend-*` or `mobile-*`; a clean tree (or `--allow-dirty`); lint and types green.
- `_extracted-idioms.md` § Tokens and § Wrappers. No token system: under `/polish`, return the raw values with counts for its step 4.5; elsewhere stop and route to `/polish`. § Surfaces, Voice, Breakpoints are optional (default 360 / 768 / 1280).
- A render (`visual-check` when installed, else Playwright). None: `--no-visual-verify`, and every row ends `pending-review`, never `done`.

## The 19 closure verbs

Each proof adds to § Procedure step 4.

### 1. consolidate-tokens

When: two or more raw values for a role a token holds. Fix: the token, at every site, in one batch. Proof: diff under 0.5 %, contrast not lower.

### 2. extract-token

When: the same raw value 3 times and no token. Fix: name it by the project's rule, add it, then verb 1. Proof: used 3 times, idioms updated.

### 3. unify-component

When: raw markup where a shared wrapper fits. Fix: map props, replace, remove dead styles. Proof: diff under 1 %. Does not fit: halt, never fork.

### 4. extract-pattern

When: 3 copies of one pattern (`THR-DRY`), no wrapper. Fix: build the wrapper, then verb 3. Proof: every copy uses it.

### 5. normalize-hierarchy

When: primary action not dominant, two primaries, skipped heading level. Fix: one primary per screen, demote the rest, fix headings. Proof: hierarchy score 80 or more.

### 6. apply-type-scale

When: a font size off the scale. Fix: nearest step by role. Proof: diff under 2 %. Looks deliberate: ask.

### 7. tighten-rhythm

When: spacing off the grid; or controls of one class in one row differing by 2 px or more. Fix: nearest step; control heights at the wrapper. Proof: heights agree per class, centres within 1 px. Inputs and buttons share the height scale; switches, checkboxes and radios keep their own size. No scale: verb 2. Measured: `scripts/measure.ts`.

### 8. simplify-density

When: two densities on one surface, or the wrong one. Fix: compact for lists and admin, comfortable for marketing. Proof: one density.

### 9. wire-empty-state

When: no rows shows a blank. Fix: headline, one line, one action. Proof: a test on empty input.

### 10. wire-loading-state

When: blank while fetching. Fix: skeleton shaped like the result, never with the data. Proof: layout shift under 0.1.

### 11. wire-error-state

When: failure shows empty, nothing, or no way out. Fix: name the failure, retry if it can help, log it. Proof: a test on a rejected call.

### 12. lift-contrast

When: text under 4.5:1, large text or control edge under 3:1; a container whose edge nothing shows. Fix: next token that passes, at the role. Proof: ratio **computed** in every state and theme. A container is "floating" only when border, shadow and surface step all fail (step under 1.2:1 to its nearest painted parent): fix the edge, never darken the page. Measured the same way: [`references/measured-from-the-render.md`](references/measured-from-the-render.md).

### 13. align-focus-ring

When: outline removed, no `:focus-visible`, focus ring under 3:1. Fix: the project's ring, 2 to 3 px. Proof: a visible keyboard indicator at every tab stop of the render.

### 14. unify-iconography

When: more than one icon set. Fix: the declared set, drop the other package. Proof: no other import.

### 15. normalize-motion

Fix: the motion token, on `transform` or `opacity`. Trigger: a duration or easing off the scale, an animated `width`, `height`, `top` or `left`, or gesture and scroll motion with no reduced-motion branch. Values: [`motion.md`](../../ai-patterns/motion.md) § The duration scale. Missing reduced motion is 2.3.3 (AAA), a house rule; moving by itself past 5 s with no pause is 2.2.2 (A).

### 16. expand-tap-target

When: hit area at 360 px under 24 px (SC 2.5.8, AA; exceptions: spacing, equivalent, inline, browser control, essential) or under 44 px (2.5.5, AAA, a house target). Fix: padding first. Proof: axe proves 24 only, with the `wcag22aa` tag; 44 needs a measured box.

### 17. unify-cta-placement

When: the main action sits elsewhere on sibling screens. Fix: the canonical place, enforced by the wrapper. Proof: same place on each.

### 18. clarify-affordance

When: an action that looks inert, an icon button with no name, a disabled button with no reason. Fix: hover and cursor, `aria-label`, the reason in view. Proof: name announced, no colour-only state.

### 19. normalize-surface

Compare the page with its prototype in `_extracted-idioms.md` § Surfaces. No prototype: use this floor and print `<surface> affordances: N/M present, missing: <list>`:

- **Data table:** sticky header, search, filter, sort, row selection with bulk actions, export, pagination, row actions, the three states, a small-screen form.
- **Dashboard:** labelled figures with context, charts in the design language, a ranked grid, a period control when data has time. Activity feed and quick actions only on a home dashboard.
- **Form, detail:** `ux-reviewer` owns the list.

Report, do not build. A table under about 50 rows needs no pagination. A new bulk, export or chart system goes to `/add-feature` or `/redesign`.

### Library controls and charts

Tokens do not reach inside these (verbs 1, 6, 12, 13, 15):

- **Library control** (PrimeVue, MUI, Ant, Vuetify): override its inner classes or theme (`:deep()`, theme tokens). Grade the render; the filter bar is the usual miss.
- **Chart:** never replace a literal with a variable a canvas cannot read. Re-theme through its own API: series, grid, ticks, legend, tooltip, empty. Check the drawn colours.

## Procedure

1. Take a row: `site`, `axis`, `closure_verb`, evidence `path:line`.
2. Capture the baseline render. It is the check for verbs 1 to 8 and 12 to 19. Verbs 9 to 11 add UI, so a component test shows the new state instead.
3. Apply one verb.
4. Verify: lint, types, component tests, the diff within tolerance, axe with `wcag22aa` and no new violation, and the trigger gone.
5. Commit alone: `polish(<surface>): <verb> — <what>`.

Diff too large or accessibility worse: revert, mark `halted`. A missing API field is a backend ticket.

## Output

```yaml
class: ui-design
subclass: <verb>
axis: <tokens | wrappers | patterns | hierarchy | type-scale | rhythm | density | states | contrast | focus | iconography | motion | tap-target | cta | affordance | surface>
site: <path:line>
canonical: <the token, wrapper, step or ratio, with its source>
divergence: <what this site does>
closure_verb: <verb>
risk: low | medium | high
citation: <WCAG criterion and level, or the project's rule>
```

Fed by `design-token-audit` (1, 2), `motion-audit` (15), `a11y-quick-check` (12, 13, 16, 18), `ui-state-scan` (9 to 11). How to spot each axis: [`axis-catalog.md`](../../ai-patterns/axis-catalog.md).
