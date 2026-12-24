---
name: lcp-audit
description: "Use when the main picture or headline of a page appears late, or Lighthouse reports a slow LCP: names the element, then finds a hero loaded lazily, with no priority, hidden in CSS, or coming from another address."
kind: skill
pack: frontend
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: lcp-audit

The largest element should be found and fetched first. Usually it is lazy, unmarked or hidden in a stylesheet.

## Run

1. **Name the element first** (next section). Without a name, five checks are five guesses.
2. `bash scripts/lcp-audit.sh <repo-root>` from this skill's folder, or read the top of each page's component whole. A first picture with no "hero" in its name is invisible to a search.

## Identifying the LCP element without the performance pack

1. Run `lighthouse-ci` on the route, production build, phone first, then desktop: they often differ.
2. Read the element from the JSON: `largest-contentful-paint-element` or `lcp-phases-insight` (Lighthouse 12.6.1), `lcp-breakdown-insight` (13).
3. Find its class, `alt` or file name in the source: that `path:line` is the citation.
4. Write `LCP element: <path:line> (lab-inferred, lighthouse-ci <phone|desktop>)`. Field data (`web-vitals-field` `attribution.target`, performance pack) outranks it.

Nothing can run: `LCP element: unidentified, scan not run`. Rows found in source stay `Unconfirmed`.

## Classes

### 1. The main picture is lazy
`loading="lazy"` on it. Lazy is right below the fold only.

### 2. No priority
No `fetchpriority="high"` and no framework flag. Only **one** element per page gets it: two cancel each other.

### 3. Found late
A CSS background, a style value or a picture added by script, with no `<link rel="preload" as="image">`. Preload only the picture confirmed.

### 4. From another address
No `preconnect` to that address.

### 5. The framework's own flag

| Framework | On the main picture |
|---|---|
| Next 16 and later | `fetchPriority="high"` or `loading="eager"`, else `preload`; `priority` is deprecated |
| Next 15 and earlier | `priority` |
| Nuxt | `<NuxtImg preload loading="eager">` |
| Astro 5.10 and later | `<Image priority>` |
| Angular | `ngSrc` with `priority` |
| Plain | `fetchpriority="high"` with `width` and `height` |

Read the version first.

Safe: a text element (its cost is font and CSS: `font-optimization`), a picture that is already first. Format and size are `image-optimization`'s. The component that draws it is never loaded lazily.

## Proof and report

Median of five, id by version: §1, §2 `lcp-lazy-loaded`, `prioritize-lcp-image` (12.6.1), `lcp-discovery-insight` (both); §3 `lcp-discovery-insight`; §4 `uses-rel-preconnect` or `network-dependency-tree-insight`. `precedents/performance.md` § 83, § 87.

One line per site, opening with its own `path:line`, the §, route, screen size, fix. Close with the element line and all five classes: `checked (k hits → m)`, `checked (manual)`, `N/A (<why>)`, `NOT-RUN (<why>)`.
