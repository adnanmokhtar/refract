---
description: "Use when asked to take the design system out of a site or screenshot, without its brand, as tokens and reusable HTML/CSS sections to restyle and own. Builds a folder, draws each page and compares it with the original; needs no project. The result looks like a clean wireframe on purpose; for a copy that looks like the original use /grab-site, for a look invented from your goals /art-direct."
kind: command
pack: ui-ux
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# /clone-design <url-or-image> [<out-dir>]

Turns an outside design into tokens, sections and pages in plain HTML and CSS, checked against the original **from the picture**.

**It copies the design language, never the brand.** Logo becomes `[LOGO]`, names become `Acme`, text is generic, photos are plain boxes. Someone who wants the site to look like the original wants [`/grab-site`](grab-site.md): say so and stop. A copy made to pass as a real brand is out of scope. Full map: [`ui-sweep.md § The ui-ux command map`](ui-sweep.md).

**Arguments:** a URL (values are measured), pictures (values are inferred and marked `~approx`), or both (measured wins) · `<out-dir>` (default `.clone/<slug>/`) · `--pages=<a,b>` · `--all-routes` (with a cap, reported when reached) · `--sections-only` · `--fidelity=<0-100>` (90) · `--max-refine=<n>` (3) · `--adopt=<tokens|pages|project>` · `--plan` ([`plan-flag.md`](../../../snippets/plan-flag.md)).

## Flow

1. **Capture.** From a URL: load it, wait for the content, close consent boxes, read computed styles (`:root`, `body`, headings, text, links, buttons, main components), the structure, and full-page pictures at 1440, 768 and 375. By default: home and one page per template. From pictures: read the same things by eye.
   A bot wall, a sign-in or a blank page: halt, `CAPTURE BLOCKED`, ask for screenshots. A URL with no browser tool and no picture: halt. Never guess a design you did not see.
2. **Distil** into `tokens.json` and `tokens.css`: colour roles, type scale and weights, spacing on the base unit, radii, elevation, breakpoints, container width. Name and count the repeated sections.
3. **Build:** `sections/<name>.html` once each; `<page>.html` files made of them; `design-system.html` with every token and section; `index.html`.
4. **Check,** then fix the worst region, draw and compare again, up to `--max-refine`.
5. **Adopt,** only with `--adopt`, by handing over: `tokens` to `/add-theme-variant`, `pages` to `/redesign`, `project` to `/scaffold-project`. Check their needs before you build. They keep their own gates.

## Gates

- **Fidelity:** each page against the original on section order, grid, width, colour difference, type, spacing, radii and shadows, not on text or photos. The number comes from a real comparison of pictures. **No tool for it: `fidelity: SKIPPED (no harness) — NOT verified`. Never write a number you estimated.** Still under the bar: `INCOMPLETE — <page>: <score> (<worst region>)`.
- **Structure:** tokens and shared sections, not one long page.
- **Self-contained:** every page opens offline with no broken request that affects the layout.
- **Brand-safe:** search the output for the brand's names, logos, linked files and copied text; replace what leaked.

## Output

```
Reference: https://shop.example.com/ (measured) → .claude/artifacts/clone-design/<iso>/
Design system: 7 colour roles · type 1.25 · spacing 8px · radii {0, 4, 999} · 9 sections
Built: .clone/shop-example-com/ · opens offline ✓ · brand replaced ✓
Fidelity: home 94 · product 84 ✗ INCOMPLETE — hero grid | SKIPPED (no harness) — NOT verified
Adopt: none. Next: --adopt=tokens or --adopt=pages
Note: design language cloned; brand identity replaced.
```

It writes only in the output folder and the artifacts folder: delete them to undo. `--adopt` lands as the other command's commits.
