---
name: image-optimization
description: "Use when pictures make a page heavy or make it jump, or when asked to check images: old formats, one size for every screen, no width and height, not lazy below the fold, a large file in a small slot."
kind: skill
pack: frontend
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: image-optimization

A picture needs the right format, the right size for the screen and its space held before it arrives.

## Run

Name the project's image tool first; every fix goes through it, and `<picture>` is written by hand only when there is none: `next/image` (WebP by default, AVIF by setting), `<NuxtImg>`, `astro:assets`, `NgOptimizedImage`, `enhanced-img`, a CDN's `format=auto`.
`bash scripts/image-optimization.sh <repo-root>` from this skill's folder; without a shell read every component that draws `<img>` or an image component and answer each §. One card used in every list is one finding.

## Classes

### 1. Old format
A `.jpg` or `.png` with no AVIF or WebP path and no CDN that picks one. Safe: SVG.

### 2. One size for all screens
No `srcset` and `sizes`. `sizes` is the width really drawn: a wrong one is worse than none, so read the layout. Safe: small fixed icons.

### 3. No space held
Neither `width` and `height`, nor an `aspect-ratio`, nor a sized class or parent. Read a project class, and one level up for `h-full`, before calling it. This is the main cause of a page that jumps. `width` and `height` give the shape, not the drawn size.

### 4. Lazy in the wrong place
Below the fold with no `loading="lazy"`; or lazy on the main picture (`lcp-audit` owns that fix; never add lazy there).

### 5. A plain `<img>` beside a framework tool
The tool gives format, sizes and space in one change.

### 6. A large file in a small slot
Files over 300 KB (group 6): find the tag that uses each and read its slot. For uploaded pictures read the function that builds the address: no width in it is the candidate.

### 7. No placeholder on large pictures
Only where the tool offers one. Low.

Read the installed version before reporting a quality or cache setting: Next 16 allows only `qualities: [75]` unless widened, and asks `localPatterns` for local addresses with a query.

## Proof and report

Bytes per page and the image audits by version (`lighthouse-ci` § Lighthouse ids by version), median of five; §3 by the layout-shift observer (V149). `precedents/performance.md` § 83.

One line per site, opening with its own `path:line`: the §, page, bytes or shift, fix in the project's tool. Position or slot not seen on a render: `Unconfirmed` with the run. Close with all seven classes: `checked (k hits → m)`, `checked (manual)`, `N/A (<why>)`, `NOT-RUN (<why>)`.

Neighbours: `lcp-audit` (priority), `seo-audit` (preview pictures), `a11y-code-scan` (`alt`).
