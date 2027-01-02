---
name: rtl
description: "Pattern: right-to-left: what logical properties do not turn, mixed text, scroll, type"
kind: ai-pattern
pack: ui-ux
---

# Pattern: RTL (Right-to-Left) Support

> **Hard rule.** New layout CSS uses logical properties (`margin-inline-start`, `text-align: start`; Tailwind `ms-` `pe-` `start-`). `dir` comes from the active language, never fixed in code. What logical properties do **not** turn gets its own `[dir="rtl"]` rule.

Turning on `dir="rtl"` solves the easy 70 %. Shadows, slide-ins, gradients and mixed text stay wrong.

## The four families logical properties do not turn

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

"Logical properties handle it" is never an answer for these: show the override, or that none is needed.

## Mixed text: the bug that survives a perfect mirror

A Latin name inside an Arabic sentence pulls the digits and punctuation beside it the wrong way. It shows only with real data. Wrap every inserted value of unknown direction in `<bdi>`:

```html
<p><bdi>{{ userName }}</bdi> - 1st place</p>
```

Known left-to-right values (phone, IBAN, code): `<span dir="ltr">`. Its own `margin-inline-start` is then its left side: put the space on its parent (`gap`), not on it. CSS `unicode-bidi: isolate` alone keeps the parent's direction; `<bdi>` also finds the value's own.

## What turns and what does not

- **Turns:** arrows, chevrons, back, undo, send; steppers, timelines and progress run from the start side.
- **Stays:** digits, phone numbers, IBANs, code, file paths, Latin logos, play and pause.

## JavaScript

In an RTL scroller `scrollLeft` is **0 at the start and negative towards the end**, so a progress written as `scrollLeft / max` is upside down. Use the sign, clamp it (Safari overshoots), or call `scrollIntoView()`.

## Type

Arabic and Hebrew need more line height (about 1.7 to 1.8) and often one size more. No letter-spacing in Arabic: it breaks the joins. Pair a real Arabic face.

## Testing

Every screen in RTL with **real translated text**; a Latin name in Arabic and the reverse; and on purpose: a card's shadow, a drawer opening, a gradient.
