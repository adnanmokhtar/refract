---
name: rtl
description: "Pattern: RTL (Right-to-Left) Support"
kind: ai-pattern
pack: ui-ux
---

# Pattern: RTL (Right-to-Left) Support

> **Hard rule.** New layout CSS uses logical properties (`margin-inline-start`, `text-align: start`). `dir` comes from the active language, never fixed in code. What logical properties do **not** turn gets its own `[dir="rtl"]` rule.

Turning on `dir="rtl"` solves the easy 70 %. Shadows, slide-ins, gradients and mixed text stay wrong.

**Use it** for Arabic, Hebrew, Persian or Urdu, now or within a year. **Not** before an i18n library is in place.

**Before you call a screen done, cite `path:line` for:** where `dir` is set, a component with logical properties, the icon flip rule, an override (or proof of none) for each of the four families below, and visual tests in RTL. "Logical properties handle it" is never an answer for those four.

## Logical properties, and the four families they do not turn

`margin-left` → `margin-inline-start` · `padding-right` → `padding-inline-end` · `left: 0` → `inset-inline-start: 0` · `text-align: left` → `start` · corners → `border-start-start-radius`. Tailwind: `ms-` `me-` `ps-` `pe-` `start-` `end-`, and the `rtl:` variant for the rest.

| Stays as written | What goes wrong | Fix |
|---|---|---|
| `box-shadow`, `text-shadow` offsets | light from the wrong side | negate x under `[dir="rtl"]` |
| `transform: translateX()`, `rotate()` | drawers enter from the wrong edge | multiply by a sign |
| `background-position` | the select arrow on the wrong side | an override, or a pseudo-element with `inset-inline-end` |
| gradients (`to right`, `90deg`) | they run backwards | `to left` in the override |

```css
:root { --dir: 1; }  [dir="rtl"] { --dir: -1; }
.drawer[data-closed] { transform: translateX(calc(var(--dir) * -100%)); }
[dir="rtl"] .icon-chevron-end { transform: scaleX(-1); }
```

## Mixed text: the bug that survives a perfect mirror

A Latin name inside an Arabic sentence pulls the digits and punctuation beside it the wrong way. It shows only with real data. Wrap every inserted value of unknown direction in `<bdi>`:

```html
<p><bdi>{{ userName }}</bdi> - 1st place</p>
```

Known left-to-right values (phone, IBAN, code): `<span dir="ltr">`. CSS `unicode-bidi: isolate` is weaker; browsers may ignore it.

## What turns and what does not

- **Turns:** arrows, chevrons, back, undo, send; steppers, timelines and progress run from the start side.
- **Stays:** digits, phone numbers, IBANs, code, file paths, Latin logos, play and pause.

## JavaScript

In an RTL scroller `scrollLeft` is **0 at the start and negative towards the end**, so a progress written as `scrollLeft / max` is upside down. Use the sign, clamp it (Safari overshoots), or call `scrollIntoView()`.

## Type and formats

Arabic and Hebrew need more line height (about 1.7 to 1.8) and often one size more. No letter-spacing in Arabic. Pair a real Arabic face. Dates and numbers through `Intl`.

## Testing

Every screen in RTL with **real translated text**; a Latin name in Arabic and the reverse; Tab order from the right; and on purpose: a card's shadow, a drawer opening, a gradient.

## Forbidden

`margin-left` or `padding-right` in new code · inserted user text with no `<bdi>` · `scrollLeft` with no sign · a back arrow that points the wrong way · a fixed `dir` on a page · mirrored digits or logos.
