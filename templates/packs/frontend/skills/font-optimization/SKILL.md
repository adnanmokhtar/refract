---
name: font-optimization
description: "Checks web fonts, or why text is invisible or jumps while a page loads: no font-display, fonts from another address, no matched fallback, too many weights, whole character sets."
kind: skill
pack: frontend
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: font-optimization

Name the font tool first: `next/font`, `@nuxt/fonts`, `@fontsource`, Fontaine already host, swap and match the fallback at build time, so read their options, not the source rules. `bash scripts/font-optimization.sh <repo-root>` from this skill's folder; without a shell read the layout, the head and every stylesheet with `@font-face`. System fonts only: every class is `N/A`.

## Classes (the number is the §)

1. **No `font-display`.** Safe: a deliberate `optional`, a face that is only `local()`.
2. **The first font is found late.** Preload the one or two faces used above the fold, with `crossorigin` (without it the file is fetched twice). Never all weights.
3. **Fonts from another address:** it blocks the first paint and shares the visitor. If it must stay: `preconnect` to the **file** address.
4. **The swap moves the text:** no fallback of the same measure (`size-adjust`, `ascent-override`).
5. **The whole character set.** Read the product's languages first: a Latin cut on a product with Arabic removes its letters.
6. **Too many files:** over two families, or weights the design never uses. Three or more weights: one variable font.
7. **Old format first,** or no `format()`.
8. **Hand-written faces beside a tool.** The tool does §1 to §4 in one change.

## Proof and report

`font-display` or `font-display-insight` by version, `cls-culprits-insight`, median of five; a swap fix is proven when the layout-shift observer names no text (V149).

One line per face, opening with its own `path:line`: the §, page, what the user sees, fix. Not seen on a render: `Unconfirmed` with the run. Close with all eight classes: `checked (k hits → m)`, `checked (manual)`, `N/A (<why>)`, `NOT-RUN (<why>)`.
