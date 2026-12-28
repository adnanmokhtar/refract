---
name: a11y-quick-check
description: "Checks one web screen, form or change for accessibility (WCAG 2.2 AA): controls with no name, errors nobody hears, mouse-only use, lost focus, low contrast, small targets, then lists what a person must test. A native screen: mobile-a11y-scan."
kind: skill
pack: ui-ux
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: a11y-quick-check

Two lanes, reported apart. **Lane A** a machine can close. **Lane B** needs a person: print it as `NOT RUN (human lane)`, never as passed and never left out. A native screen (React Native, Flutter, Compose, SwiftUI): `Lane A: N/A (native UI)`.

With the frontend pack installed, `a11y-code-scan` and `a11y-scan` own the full class list for a whole repo; this is the fast path for one surface. Without it, this is the static check for every class below.

## Lane A2: the code

`bash scripts/a11y-quick-check.sh <folder or files>` (no argument: the changed files). It prints one `== §N` group per class (§4a lists every field; §8e to §10 are drag, target size, zoom, sticky bars, route changes, pointer and key criteria). **Read every file in scope whole first**, then use the hits: the script cannot see a label in a parent, and an empty group is not a pass.

**Write three lists** and answer for every item, not for a sample: every field, every message shown after an action, every dialog or composite widget. Without Bash, build them by searching.

| § | What gets missed | WCAG |
|---|---|---|
| 1 | A plain element with a click: a row, a card, a list item. Is there a keyboard path to the same action? | 2.1.1 A |
| 2 | Icon-only or symbol-only control with no name; a name that lacks the visible text; no `alt` | 4.1.2, 1.1.1, 2.5.3 A |
| 3 | Outline removed with no visible replacement | 2.4.7 AA |
| 4 | **Each field.** A placeholder, a nearby heading or an unlinked `<label>` is not a name; search and filter boxes count | 1.3.1, 3.3.2, 4.1.2 A |
| 5 | **Each message** (error, saved, count, toast): `role="alert"`, or a `role="status"` region already in the page before the text. **Each field error:** `aria-invalid`, and `aria-describedby` pointing at the text | 4.1.3 AA, 3.3.1, 1.3.1 A |
| 6 | Dialog or drawer: focus moves in, Tab stays in, Escape closes, focus returns. Which is missing? | 2.4.3, 2.1.2 A |
| 7 | Tabs, menus, lists, combo boxes: arrow keys and a state attribute that changes. Positive `tabindex`, `aria-hidden` on a control | 2.1.1, 4.1.2 A |
| 8 | Paste blocked at sign-in; `autocomplete` off or absent on the person's own data; a field change that navigates; hover content not on focus; video with no captions; drag as the only pointer way | 3.3.8, 1.3.5, 2.5.7 AA; 3.2.1, 3.2.2 A; 1.4.13 AA |
| 9 | Client-side navigation: title and focus, or a framework announcer. `lang`, zoom blocked, skip link, one `main`; a sticky bar over the focused control; meaning by colour alone | 2.4.2, 3.1.1, 2.4.1, 1.4.1 A; 1.4.4, 2.4.11 AA |

**Contrast:** `python3 -I ../design-token-audit/scripts/contrast.py <root>` prints the failing token pairs in **every** theme. Without tokens **compute** each pair, at default, hover and focus. `#999 on #fff → 2.85:1 ✗ AA`. A pair you cannot resolve prints `contrast: SKIPPED (pair unresolved)`. Placeholder text counts; disabled controls do not.

**Drop a candidate** when a headless library, native element, shared field wrapper, visible ring or the toast library's own live region already does the job: cite that line ([`precedents/ui.md`](../../../../snippets/precedents/ui.md) § 11–34). Every A and AA criterion with its lane: [`references/success-criteria.md`](references/success-criteria.md).

## Lane A1: axe on one route (needs a browser)

Run `a11y-scan` §1 on the route in the state that shows the surface, light and dark, desktop and 360 px. Without the frontend pack, one `.options()` call, because chained calls overwrite each other:

```ts
const r = await new AxeBuilder({ page }).options({ runOnly: { type: 'tag', values: ['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa', 'wcag22aa'] } }).analyze();
```

Prove the surface drew first; a sign-in page is `RENDER BLOCKED`. No browser: `SKIPPED (no harness)`. List `incomplete` nodes. A Lighthouse score is not a pass.

## Lane A3: target size

24 × 24 px is SC 2.5.8, **AA**, the floor (exceptions: spacing, inline links, an equal control elsewhere, browser defaults, essential size). 44 × 44 is SC 2.5.5, **AAA**, a house target: never call it AA. axe checks 24 px only with the `wcag22aa` tag; without it print `target-size: NOT RUN`. A 44 px claim needs a measured box.

## Lane B: for a person

Screen reader, 5 minutes (names, roles, errors spoken as they appear) · keyboard only · reduced motion switched on in the system · 200 % zoom and 320 px, nothing lost and no sideways scroll outside a table (1.4.10).

## Output

```
## A11y quick-check · <screen> · <date>
Lane A: A1 SKIPPED (no harness) · A2 §1 to §9 read, 11 files · contrast 6 pairs × 2 themes · A3 NOT RUN
1. src/cart/Crud.vue:19  icon-only submit has no name · WCAG 4.1.2 (A) · fix: aria-label="Delete line"
2. src/cart/Coupon.vue:52  error text is never announced · WCAG 4.1.3 (AA) · fix: role="alert"
Looked, none: §3, §6, §7
Verification: 5 candidates → 2 findings · 0 unconfirmed · 1 hardening · 0 pre-existing · 2 refuted
Lane B: NOT RUN (human lane): screen reader, keyboard, reduced motion, zoom
```

**Every** confirmed finding is listed, at its own `path:line` (the field, the message, the control). AAA and house targets are Hardening. Rows are `self-verified`; `@ux-reviewer` judges them ([`refute-before-report.md`](../../../../snippets/refute-before-report.md) § 10). Never print a coverage percentage, "accessible" or "compliant".
