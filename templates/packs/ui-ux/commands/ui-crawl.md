---
description: "Use when asked to open every route of a frontend in a real browser and say what is broken: page and console errors, failed requests, sideways scroll, axe accessibility faults, dialogs and dropdowns that do not open, with screenshots at three widths, dark and right-to-left, ranked. Detects only; /ui-crawl-fix repairs. Not for measured design quality (/ui-sweep) or a review of the source (/design-review)."
kind: command
pack: ui-ux
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /ui-crawl [<scope>]

Signs in once, visits every route, reports what is broken. Changes no product code. Frontend only. Full map: [`ui-sweep.md § The ui-ux command map`](ui-sweep.md).

**Needs:** a running dev server (default `http://localhost:3000`); a test account with wide rights, its credentials in `tests/crawl/.env` only (ignored by git, never printed); `@playwright/test` and `@axe-core/playwright` (installed when absent).

**Flags:** `<scope>` modules, by comma · `--smoke` one route per module · `--filter=<substr>` · `--full-matrix` adds dark with right-to-left, and mobile dark · `--skip-interactions` · `--refresh-inventory` · `--workers=N` (3) · `--no-dark` · `--no-rtl`.

## Files

| File | Holds |
|---|---|
| `ai/audits/ui-crawl-inventory.json` | routes, with the number of tabs, dialogs and dropdowns |
| `ai/audits/ui-crawl-findings.json`, `.md` | findings, ranked, and `skipped[]` / `## Not captured` |
| `tests/crawl/.screenshots/`, `.report/` | pictures and traces |

The first run writes the harness into `tests/crawl/` (`auth.setup.ts`, `ui-crawl.spec.ts`, `aggregate.ts`, `lib/inventory.ts`, `lib/probe.ts`, and `lib/measure.ts` copied from `.claude/skills/ui-design-sweep/scripts/measure.ts`) and prints `scaffold: written`. Later runs reuse it, through `crawl` scripts in `package.json`.

## 1. Inventory

Read every route from the router, and each page's dialogs, dropdowns and tabs by the **project's own** component names (`.claude/_extracted-idioms.md § Wrappers`), then the library's, then by role (`tab`, `dialog`, `aria-haspopup`). When only roles were used, record `dialog-detection: aria-role fallback`: a small count is then a limit, not a result.

## 2. Sign in, and prove it

Open a page that needs a session: the address is not the sign-in page and a known element shows. If not: halt, `RENDER BLOCKED — establish an authenticated session and re-run`. Save the session only after that, else you crawl the sign-in page a hundred times and report it clean.

## 3. Crawl, per route

- Move inside the app (`navigateInApp`); a full load per route signs in again each time and is soon refused. Many blocked routes: suspect the harness first.
- **First check for a block.** On the sign-in page or a 403: mark `BLOCKED` and capture nothing.
- Wait for the page's own content, never for `networkidle`. 90 s limit; then `loadOk: false`.
- Record console errors, page errors, failed requests, 4xx and 5xx.
- Pictures: 375×812, 768×1024, 1440×900, desktop dark, desktop right-to-left. Sideways scroll at each width.
- axe with `wcag2a`, `wcag2aa`, `wcag21a`, `wcag21aa`, `wcag22aa` in **one** `.options()` call (a later call drops them; `target-size` needs the last tag). List `incomplete` nodes for review. The recipe is in `a11y-scan` when installed.
- Click through tabs (up to 8), then up to 3 dialogs and 3 dropdowns; a picture of each; close with Escape.

Skipped routes are listed too: `dynamic-param-no-seed`, `full-screen-editor`, `auth-page`.

## 4. Rank

Only rendered routes are scored. A blocked or skipped one never counts as clean.

```
score = 100 if !loadOk + 20×pageErrors + 10×(5xx or failed) + 8×axe_critical
      + 6×(dialogs tried, none opened) + 5×consoleErrors + 4×axe_serious
      + 4×overflow_at_viewport + 3×4xx (not auth) + 2×axe_moderate
critical ≥ 80 · high ≥ 30 · medium ≥ 10 · low below
```

## Output

```
[setup] session: OK (dashboard opened, not the sign-in page)
[aggregate] rendered: 137 | skipped/blocked: 28 (dynamic-param-no-seed=12, permission-blocked=7, …)
[aggregate] severity (rendered only): critical=0 high=1 medium=49 low=87
[aggregate] top issues: color-contrast (778 nodes / 79 routes), button-name (347/22), label (338/38)
[aggregate] reports: ai/audits/ui-crawl-findings.md · .json
```

End the report with `## What to do next`:
- mechanical (names, labels, missing `rel`, fixed text): `/ui-crawl-fix`; contrast in a token: `/polish lift-contrast`;
- behaviour (a dialog that does not open, a page that does not load, 5xx, overflow): a person, or `/fix-bug`;
- a whole surface that is weak: `/ui-sweep`, `/redesign` or `/art-direct`;
- not captured: sign in, widen the account or add seed data, and run again.
