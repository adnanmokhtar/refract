---
name: lighthouse-ci
description: "Measures how fast a page loads, sets or checks a speed budget in CI, or says why a page got slower: Lighthouse on the production build, median of five, the cause named, then the right speed check to run next."
kind: skill
pack: frontend
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: lighthouse-ci

The one skill of this pack that measures speed. Median of five runs on the production build (`THR-LHCI`), or the number is not a number. Every failure names the metric, the value, the budget and the cause.

## Run

1. Build and serve production (`vite preview`, `nuxi preview`, `next start`), never the development server.
2. `npx lhci autorun --config=./lighthouserc.json` with `@lhci/cli` pinned to the project's version: it decides the Lighthouse major and the audit ids (below), and a baseline from one major is not compared with another. No config: start from `references/lighthouserc.json` and set the project's own routes and budgets; stricter on a phone.
3. Read `.lighthouseci/`. `lhci assert` knows only fixed budgets: a comparison needs a stored series (§ Baseline registration); else write `baseline: none`.
4. `bf-cache` failed: read `notRestoredReasons` and cite them.
5. **Name the cause**, stop at the first that answers: the file (`bundle-analyze` names it), the changes since the baseline's commit (`git log "$BASELINE_SHA..HEAD" -- src/ package.json`: package changes first), a run on the middle commit. None: `likely cause: unattributed (<N> commits in <sha>..<sha>)`.
6. Stop the server.

There is no INP in a page-load run: TBT is TBT. INP comes from field data, or `INP: field source unavailable`. A failing row is run again before it blocks. A budget is loosened only by a written decision.

## Triage routing

Run this skill first, then only the row that failed.

| Failed | Next | Stop when |
|---|---|---|
| LCP | `lcp-audit`; then `image-optimization`, `font-optimization` or `streaming-ssr` by what the element waits for | element and slowest part named |
| CLS | `critical-path-scan` §3, `font-optimization` §4, `image-optimization` §3 | the moving element's line |
| TBT, script size | `bundle-analyze`, then the `code-splitting` pattern | file and its import named |
| `server-response-time` | `streaming-ssr`, then `ssr-audit` | the waiting call and its time |
| `bf-cache`, or slow between pages | `routing-scan` N3 | the listener's line |
| Clean here, users complain | `web-vitals-field` (performance); without it say `field source unavailable` | |
| SEO, accessibility | `seo-audit`, `a11y-scan` | |

Give one list, ordered by time or bytes won for each file touched, and say which item closes the budget. With the performance pack, `/perf-audit` does this instead.

## Lighthouse ids by version

`@lhci/cli` 0.15.x holds Lighthouse 12.6.1, which ships both sets; 0.16 and later (0.18.0 needs Node 22.19) and `npx lighthouse` hold 13, with only the `-insight` ones. Assert the insight id, and the old one beside it while CI uses 0.15. An id the runner does not ship reads `blocked (id absent in Lighthouse <v>)`, never PASS.

| Class | Only in 12.6.1 | In 13 (and, except the first, in 12.6.1) |
|---|---|---|
| LCP element | `largest-contentful-paint-element` (informative); `lcp-phases-insight` | `lcp-breakdown-insight` |
| LCP lazy / not prioritised | `lcp-lazy-loaded`, `prioritize-lcp-image` | `lcp-discovery-insight` |
| Render-blocking | `render-blocking-resources` | `render-blocking-insight` |
| Third parties | `third-party-summary`, `third-party-facades` | `third-parties-insight` (no facade audit) |
| Legacy JS | `legacy-javascript` | `legacy-javascript-insight` |
| Duplicated JS | `duplicated-javascript` | `duplicated-javascript-insight` |
| Images | `uses-responsive-images`, `modern-image-formats`, `uses-optimized-images`, `offscreen-images` | `image-delivery-insight` |
| Fonts | `font-display` | `font-display-insight` |
| Preconnect | `uses-rel-preconnect` | `network-dependency-tree-insight` |

The same id in both: `cls-culprits-insight`, `layout-shifts`, `unsized-images`, `largest-contentful-paint`, `cumulative-layout-shift`, `total-blocking-time`, `server-response-time`, `bf-cache`, `resource-summary`, `unused-javascript`.

## Output

One row per metric: `PASS|FAIL|INFO  <metric>  <value>  (budget <n>)  <against baseline>`, then the likely cause with its source, then what was run next, then the report path.

## Baseline registration

A regression relative to the base needs a stored series. Register one metric per route in the behavioural-baseline registry (`.claude/baselines/main/manifest.json`) as kind `performance`:

```bash
bash .claude/scripts/baseline-capture.sh register --id=lcp-products-mobile --kind=performance \
  --engine=frontend/lighthouse-ci --scope='src/**,package.json,vite.config.*' \
  --command='bash scripts/perf/lighthouse-metric.sh /products largest-contentful-paint' \
  --harness=scripts/perf/lighthouse-metric.sh --artifact=.claude/baselines/main/lcp-products-mobile.samples.json \
  --compare=perf --unit=ms --cadence=nightly
```

- The harness builds and previews its own checkout, runs **one** Lighthouse collection and prints **one** number: the metric's `numericValue`. G4 runs it in a worktree at the base sha too. For the performance score, print `categories.performance.score` and add `--higher-is-better`.
- `--artifact` is a samples file the capture writes. `lighthouserc.json` and `.lighthouseci/` stay as they are and are not registered.
- **Gate G4**, in CI, nightly: `behavior-diff.py --gate=G4` drives `perf-compare.py`, base and head interleaved, at least 10 runs a side (`THR-PERF-REGRESSION`). `TOO-NOISY` is common: a refusal, reported UNVERIFIED and never as a pass. Nothing re-runs until the number turns green.
- A G4 `REGRESSION` is not explained by an acceptance criterion: `changes_baseline` explains G14 diffs only. An accepted slowdown needs a human waiver (`THR-WAIVER`: owner, expiry, reason, ticket). Re-recording the samples file needs a criterion naming `lcp-products-mobile` in `changes_baseline`, or `test-integrity.py` fails it as `undeclared-baseline-rewrite`. Relaxing a budget is never the fix.
