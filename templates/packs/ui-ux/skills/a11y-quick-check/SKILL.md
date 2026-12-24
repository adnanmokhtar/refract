---
name: a11y-quick-check
description: "Use when asked to check a screen, form, component or change for accessibility (WCAG 2.2 AA) before merge or release. Finds fields and buttons with no name, errors a screen reader never announces, mouse-only controls, lost focus, dialogs that do not hold focus, broken tabs and menus, low contrast and small targets, then lists what a person must still test."
kind: skill
pack: ui-ux
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: a11y-quick-check

Two lanes, reported apart. **Lane A** a machine can close. **Lane B** needs a person: print it as `NOT RUN (human lane)`, never as passed and never left out.

Web pages only. A native screen (React Native, Flutter, Compose, SwiftUI) goes to `mobile-a11y-scan`; without it print `Lane A: N/A (native UI)`.

With the frontend pack installed, `a11y-code-scan` and `a11y-scan` own the full class list for a whole repo; this is the fast path for one surface. Without it, this skill is the static check for every class below.

## Lane A2: the code

`bash scripts/a11y-quick-check.sh <folder or files>` (no argument: the changed files). It prints one `== §N` group per class (§4a lists every field; §8e to §10 are drag, target size, zoom, sticky bars, route changes, pointer and key criteria). **Read every file in scope whole first and write down everything wrong**, then use the hits and the questions below for what you missed: the script cannot see a label in a parent, and an empty group is not a pass.

**Write three lists first** and answer for every item, not for a sample: every field, every message shown after an action, every dialog or composite widget. Without Bash, build the same lists by searching the words in brackets.

| § | Question | WCAG | Search |
|---|---|---|---|
| 1 | A plain element with a click: is there a native control or a role, `tabindex` and key handler? | 2.1.1 A | `<div`, `<li`, `<tr` with `onClick`, `@click` |
| 2 | Icon-only or symbol-only button or link: a name? Image: `alt`? Does the name contain the visible text? | 4.1.2, 1.1.1, 2.5.3 A | `<button`, `<svg`, `<img` |
| 3 | Focus outline removed: a visible replacement? | 2.4.7 AA | `outline: none`, `outline-none` |
| 4 | **Each field:** a `<label for>` equal to its `id`, a wrapping label, `aria-label` or `aria-labelledby`? A placeholder, a nearby heading or an unlinked `<label>` is not a name. | 1.3.1, 3.3.2, 4.1.2 A | `<input`, `<select`, `<textarea`, `<label` |
| 5 | **Each message** (error, saved, count, toast): spoken? `role="alert"`, or a `role="status"` region already in the page before the text. **Each field error:** `aria-invalid`, and `aria-describedby` pointing at the text? | 4.1.3 AA, 3.3.1, 1.3.1 A | `error`, `message`, `toast`, `aria-live` |
| 6 | Dialog or drawer: focus moves in, Tab stays in, Escape closes, focus returns? Which is missing? | 2.4.3, 2.1.2 A | `role="dialog"`, `aria-modal`, `fixed inset-0` |
| 7 | Tabs, menus, lists, combo boxes: arrow keys and a changing `aria-selected`, `aria-expanded` or `aria-checked`? Positive `tabindex`, `aria-hidden` on a control? | 2.1.1, 4.1.2 A | `role="tab`, `role="menu`, `tabindex` |
| 8 | Sign-in: paste blocked, `autocomplete` off or absent on the person's own data? A field change that navigates? Hover content also on focus, closed by Escape? Video with captions? Is drag the only pointer way? | 3.3.8, 1.3.5, 2.5.7 AA; 3.2.1, 3.2.2 A; 1.4.13 AA | `onPaste`, `autocomplete`, `onChange`, `onMouseEnter`, `<video` |
| 9 | Client-side navigation: title changes and focus moves, or a framework announcer? `lang` on `<html>`, zoom allowed, skip link, one `main`? A sticky bar over the focused control? Meaning by colour alone? | 2.4.2, 3.1.1, 2.4.1, 1.4.1 A; 1.4.4, 2.4.11 AA | router file, `<html`, `viewport` |

```
BAD:  <input placeholder="Search" />      · {error && <p className="text-red">{error}</p>}
GOOD: <label htmlFor="q">Search</label><input id="q" />
      <input aria-invalid={!!error} aria-describedby="q-err" /> <p id="q-err" role="alert">{error}</p>
```

**Contrast:** with tokens, `python3 -I ../design-token-audit/scripts/contrast.py <root>` prints the failing pairs in **every** theme. Else **compute** each pair, at default, hover and focus. `#999 on #fff → 2.85:1 ✗ AA`. A pair you cannot resolve prints `contrast: SKIPPED (pair unresolved)`. Placeholder text counts; disabled controls do not.

**Drop a candidate** when a headless library (Radix, React Aria, Headless UI, CDK) or native element owns the behaviour, a shared field wrapper sets the label and links, a visible ring replaces the outline, or the toast library has its own live region. Cite that line. More: [`precedents/ui.md`](../../../../snippets/precedents/ui.md) § 11–34. Every WCAG 2.2 A and AA criterion with its lane: [`references/success-criteria.md`](references/success-criteria.md).

## Lane A1: axe on one route (needs a browser)

Run `a11y-scan` §1 on the route in the state that shows the surface, light and dark, desktop and 360 px. Without the frontend pack, one `.options()` call, because chained calls overwrite each other:

```ts
const r = await new AxeBuilder({ page }).options({ runOnly: { type: 'tag', values: ['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa', 'wcag22aa'] } }).analyze();
```

Prove the surface drew first; a sign-in page is `RENDER BLOCKED`. No browser: `SKIPPED (no harness)`. List `incomplete` nodes. A Lighthouse score is not a pass.

## Lane A3: target size

- **24 × 24 px** is SC 2.5.8, **AA**: the floor, with exceptions for spacing, inline links, an equal control elsewhere, browser defaults and essential size.
- **44 × 44 px** is SC 2.5.5, **AAA**: a house target. Never call it AA.

axe checks 24 px only with the `wcag22aa` tag; without it print `target-size: NOT RUN`. A 44 px claim needs a measured box.

## Lane B: for a person

1. **Screen reader, 5 minutes** (VoiceOver, NVDA, TalkBack): names, roles and states spoken, errors spoken as they appear.
2. **Keyboard only:** every action, visible focus, no trap, Escape returns focus.
3. **Reduced motion** switched on in the system.
4. **200 % zoom and 320 px:** nothing lost, no sideways scroll outside a table (1.4.10).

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

- **Every** confirmed finding is listed, with its own `path:line` (the field, the message, the control), the criterion and its level, and a fix. AAA and house targets are Hardening.
- Rows are `self-verified`; `@ux-reviewer` judges them ([`refute-before-report.md`](../../../../snippets/refute-before-report.md) § 10). Never drop one silently.
- Never print a coverage percentage, "accessible" or "compliant".
