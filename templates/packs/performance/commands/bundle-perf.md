---
description: "Use when asked why a web page loads slowly, why the bundle is big, or to check page-load speed or Core Web Vitals before release. Checks JavaScript per route, largest image, fonts, images, server rendering, third parties, input delay and asset caching, and ranks them by bytes and lab or field data. Read-only. Mobile apps: /optimize-bundle."
project_kind: browser   # requires a rendered UI layer; see templates/packs/_project-kind.md
allowed-tools: [Read, Write, Grep, Glob, Bash, Task, Skill]
---

# /bundle-perf [routes | --changed] [--plan]

Finds what makes a web page load or respond slowly. Edits nothing; `/perf-fix` does.

A defect exists when code, build output, bytes or a failed audit shows it. Its cost is a separate claim: lab median or field data, else "cost not measured". A defect is never dropped because nobody measured it.

## 1. Scope
- `--changed`: client files in the diff. Else the routes given, or all routes, ranked by traffic when known (else landing, product, search, checkout first).
- Read the route table, client entry, bundler config, `package.json`, the HTML head and server start-up first. Note the framework, server rendering, React Compiler, and whether `web-vitals` already reports.
- Budget: `ai/runtime/perf-budgets.md`, `.size-limit*` or a `lighthouserc` assertion; else 150 KB brotli per route, printed as a default. No project budget is itself a low finding, never "over budget".

## 2. The questions
About 60 client files or fewer: no helpers. Read each whole first and write down everything wrong, with its `path:line`; then ask every row for what you missed. More: run the owner skills of the rows that apply, or split the files among at most 4 helpers. An owner is opened when its row needs proof. The frontend pack may be absent: ask the question anyway.

| Row | Ask | Safe when | Owner |
|---|---|---|---|
| B1 | Does the entry or shared layout pull a heavy or whole library, or a route that could load later? | named import that tree-shakes, a route chunk | `bundle-analyze`, `code-splitting` |
| B2 | Two versions of one package; unused files or exports? | server-only duplicate | `bundle-analyze` §4, §5 |
| B3 | Chunks too small, or a lazy import with no fallback or error boundary? | | `code-splitting` |
| B4 | Polyfills or an old target for browsers nobody supports? | a `nomodule` bundle | `bundle-analyze` §6 |
| B5 | Dev-only code in the build output? | source guarded by a build flag | `bundle-analyze` §7 |
| L1 | Is the largest image lazy, found late, or without `fetchpriority="high"`? | a text element | `lcp-audit` |
| L2 | Scripts or styles in `<head>` that block the first paint? | `defer`, `async`, inlined critical CSS | `critical-path-scan` §1 |
| L3 | Images bigger than shown, old format, no `srcset`? | the framework's image part | `image-optimization` |
| L4 | Images below the fold not lazy? | | `image-optimization` §4 |
| L5 | The main content behind `lazy()`? | | `code-splitting` |
| C1 | Images, embeds or late content with no reserved size? | width and height, `aspect-ratio` | `image-optimization` §3 |
| F1 | Fonts: hidden text, remote CSS, no preload, no subset, too many? | `font-display: swap` with a matched fallback | `font-optimization` |
| T1 | Does the server wait for everything before the first byte? | streaming, a loading state | `streaming-ssr` |
| T2 | A client boundary high in the tree that ships server work? | | `ssr-audit` |
| N1 | Full reloads inside the app, no prefetch, something that blocks the back cache? | | `routing-scan` N1 to N8 |
| I1 | Long work, layout reads after writes, or wide re-renders in an input handler? | yields, compiler, small state | `inp-responsiveness` (this pack) |
| I2 | A long list rendered whole? | virtualised, paged | `list-virtualization` |
| I3 | Third-party script on the critical path? | late, after consent | `critical-path-scan` §2 |
| I4 | A virtual list with index keys or no reserved height? | | `list-virtualization` |
| W1 | Requests in a chain, or one per row? | one call, parallel | `client-data-scan` §1 |
| D1 | Hashed assets with no long `immutable` caching, or no compression? | set at the proxy or CDN | `caching-scan` §6, `request-path-scan` §6 |
| X1 | Listeners, timers or observers left after navigation; content inserted late? | cleanup on unmount | `render-correctness-scan` §2, `critical-path-scan` §3 |
| M | Is there a lab and a field source? | | `lighthouse-ci`, `web-vitals-field` |

## 3. Refute
For each candidate read the importer, the bundler config, the framework default and the CDN config. Drop it when one makes it safe. Then find the same cause elsewhere and list every site.

## 4. Measure (with a shell)
- **Bytes per route**: production build, brotli, same command. Two builds of one commit must match; then a difference is exact ([`proof-oracles.md`](../../../snippets/proof-oracles.md) § "Bytes per route").
- **Lab**: `lighthouse-ci` on the production build, 5 runs, the median, mobile and desktop. Measure the noise with three re-runs; inside it is `NO-CHANGE`. Never a dev server, never one run.
- **Field**: `web-vitals-field`, p75 per route over 28 days. Input delay (INP) is field-only: a lab figure is a stand-in and is labelled so. Vitals for in-app navigation come only from Chromium 151 and later.
- No shell or no harness: `SKIPPED [no-harness: <what is needed>]`.

**Severity.** BLOCKER: the main entry grows by over 50 KB brotli in one change. HIGH: dev code in the build, a route over twice its budget, the measured largest image lazy or late on a top route, a poor field value (LCP over 4 s, INP over 500 ms, CLS over 0.25) with its cause. MEDIUM: over budget, or a middling field value with its cause. LOW: the rest. An owner's own rule wins for its row.

## 5. Report
```
## /bundle-perf: <routes>: NO-GO | GO-UNVERIFIED (<n>) | GO
Budget: <source>   Build: <tool, commit>   Bytes per route: <route n KB br> …
- <SEVERITY> <path:line>: <row> <what is wrong> → <effect, measured or ESTIMATED> → <fix>. Also at: <path:line>, …
Unconfirmed: same line + the build, run or query that settles it
Verification: <n> candidates → <f> findings · <u> unconfirmed · <r> cleared
Rows: B1 found 1 · B2 looked, none · … · T1 N/A (no server rendering) · M not run (<why>)
```
- Cleared code is a count, with no path. Name every row.
- **Every** confirmed finding is listed, never only the top ones. Then add anything else wrong that no row named.
- NO-GO: a finding at HIGH or above. GO-UNVERIFIED: a HIGH unconfirmed, a row not looked at, no budget, or no field source for input delay; name each. Else GO.
- Every number carries `measured (<tool, runs>)` or `ESTIMATED (<model>)`.
- Save to `ai/runtime/bundle-perf-<date>.md` when you can write. `--plan` ([`plan-flag.md`](../../../snippets/plan-flag.md)) writes the ranked fixes to `.claude/plans/` instead of the closing list.
- End with `## What to do next`: one numbered list, biggest saving first, each with its place, fix and the re-measure that proves it ([`review-action-plan.md`](../../../snippets/review-action-plan.md)). Then `/perf-fix ai/runtime/bundle-perf-<date>.md`. A fix can move the cost: a split adds round trips, a late widget adds input delay, a font change can hide text again.
