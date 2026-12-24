---
name: web-vitals-field
description: "Use when asked for real-user page speed, Core Web Vitals, or why input feels slow in production. Sets up field measurement with attribution, so a poor INP, LCP or CLS names the element and the part that is slow. Lab tools cannot measure INP."
project_kind: browser   # requires a rendered UI layer; see templates/packs/_project-kind.md
kind: skill
pack: performance
allowed-tools: [Read, Grep, Glob, Bash]
---

# web-vitals-field

A field number without the element and the slow part is not a finding.

## Steps

1. Install the library: `pnpm add web-vitals` (a new dependency: ask first).
2. Send each metric from the **attribution** build. The plain import has no `attribution`.
   ```ts
   import { onINP, onLCP, onCLS, onTTFB, onFCP } from 'web-vitals/attribution';
   const send = (m) => navigator.sendBeacon('/rum', JSON.stringify({ route: location.pathname, ...m })); // no route, no step 3
   onINP(send); onLCP(send); onCLS(send); onTTFB(send); onFCP(send);
   ```
   Flush on `visibilitychange` or `pagehide`, never `unload`: that disables the back cache. Send no personal data.
3. Group by route and by attributed element, and judge the **p75** over 28 days, mobile and desktop apart. One user is noise.
4. Compare with CrUX (History API or PageSpeed Insights). That p75 is what "passing" means.

## Read the attribution

| Metric (good) | Field | It means | Go to |
|---|---|---|---|
| INP (≤ 200 ms) | `interactionTarget`, `interactionType` | the element to fix | `inp-responsiveness` |
| | `inputDelay` | the main thread was busy before the handler | split long tasks |
| | `processingDuration` | the handlers are slow | yield, do less |
| | `presentationDelay` | slow render or layout after | smaller update |
| | `longAnimationFrameEntries[].scripts[]` `.invoker`, `.sourceURL` | the script that blocked | its owner |
| LCP (≤ 2.5 s) | `target` (once `element`), `url` | the largest element | `lcp-audit` |
| | `timeToFirstByte` | the server | `streaming-ssr` |
| | `resourceLoadDelay` | found late | preload, priority |
| | `resourceLoadDuration` (once `resourceLoadTime`) | too big or far | compress, CDN |
| | `elementRenderDelay` | blocked after loading | scripts and styles |
| CLS (≤ 0.1) | `largestShiftTarget`, `largestShiftValue`, `loadState` | what moved, how much, when | reserve space |

TTFB is good at ≤ 800 ms in the field; Lighthouse's lab audit uses 600. Say which one a value failed.
No long-frame entries may only mean that the browser lacks that API.

INP poor: `bash .claude/skills/web-vitals-field/scripts/inp-scan.sh [UI root ...]` prints candidate handlers by the detector numbers of `inp-responsiveness`. The attributed element decides which one is real.

## In-app navigation
Chrome 151 and later report vitals per route change with `reportSoftNavs: true`. Your own data only, Chromium only; CrUX does not include them. Elsewhere mark route starts and ends with `performance.mark`.

## Output

```
Field vitals: p75, 28 days, <mobile | desktop>   source: <RUM, CrUX>
<metric> <value> GOOD | NEEDS-WORK | POOR  (good ≤ <n>)
  → <element> · <part> <n> ms of <total> · script <url>
  → fix: <where it goes>
```

## Do not
- Cite a lab INP as the measurement, or claim pass or fail with no field p75.
- Present per-route vitals as covering every browser.
