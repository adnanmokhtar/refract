---
name: lazy-loading
description: Pattern for deferring code, data, media and hydration until they are needed. What to defer, what never to defer, and how to prove it paid.
kind: ai-pattern
pack: performance
project_kind: browser   # requires a rendered UI layer; see templates/packs/_project-kind.md
---

# Pattern: Lazy loading

> **Hard rule.** Defer only what a measurement says is worth it. Never defer the largest above-the-fold image, critical CSS or the auth check. Everything deferred has a placeholder that keeps its space, and a retry or fallback when loading fails.

## What to defer

| What | How | Owner (frontend pack, when installed) |
|---|---|---|
| Routes | the framework's lazy route, with a placeholder and an error boundary | `code-splitting` 2 to 4 |
| Heavy modules (charts, editors, maps, PDF) of about 50 KB and up | dynamic import on first use | `code-splitting` 1, `bundle-analyze` |
| Whole-library imports | path imports, or the bundler's optimizer | `code-splitting` 5 |
| Images below the fold | `loading="lazy"` with width and height | `image-optimization` §3, §4 |
| Long lists (over about 100 rows) | draw only the visible rows | `list-virtualization` |
| Third-party scripts | after a gesture or when idle; never twice | `critical-path-scan` §2 |
| Videos off screen | `preload="none"`, play when visible | this page |
| Dialog bodies, unopened tabs | mount and fetch on open | this page |
| Interactive islands | see below | this page |

## What not to defer
- The hero image: eager, `fetchpriority="high"`, in the first HTML (`lcp-audit` §1).
- Modules under 5 KB, or needed on every route: the extra round trip costs more. Fifty tiny chunks are slower than five.
- Boot data and permissions: the user sees a flash of the wrong page.

## Islands: when to hydrate
Page load: only what is interactive above the fold. Idle: can wait. **Visible: the default below the fold.** Media query: controls for one screen size. Client only: cannot render on the server. Directive names differ by framework: take them from its docs. A resumable framework has no such schedule.

```astro
<Comments client:visible />
```

## Detectors

```bash
FX=(-g '!**/node_modules/**' -g '!**/{dist,build,.next,.nuxt,.output,.svelte-kit,coverage}/**' -g '!**/{test,tests,__tests__,e2e,fixtures}/**' -g '!**/*.{test,spec,stories}.*' -g '!*.{md,mdx}')
# L1 islands hydrated eagerly
rg -n --no-heading --pcre2 '\bclient:load\b|<Lazy\w+(?![^>]*\bhydrate-)' -g '*.{astro,vue}' "${FX[@]}" .
# L2 off-screen video fetched eagerly
rg -n --no-heading --pcre2 '<video\b(?=[^>]*\bautoplay\b)(?![^>]*\bpreload=["\x27]none)|<video\b[^>]*\bpreload=["\x27]auto' -g '*.{html,jsx,tsx,vue,svelte,astro}' "${FX[@]}" .
```

1. **L1**: a finding when the island is below the fold and its hydration costs measured main-thread time. Proof: that long task leaves the load window.
2. **L2**: a finding when the video is outside the first screen. Proof: its bytes leave the load window.

Report each as `checked (k hits, m findings)` or `N/A (<reason>)`.

## Prove it
Cite the bytes per route from `/bundle-perf` before proposing, and again after with the same build. Check field LCP and INP: a deferred widget can move its cost into the first click. Watch failed dynamic imports.
