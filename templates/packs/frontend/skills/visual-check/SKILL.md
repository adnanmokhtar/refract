---
name: visual-check
description: "Use to check that a UI change did not alter other screens, or before a release: compares every route with its saved picture in each language, theme and width; owns the saved sign-in and the rule that a login page is never a pass."
kind: skill
pack: frontend
allowed-tools: [Read, Grep, Glob, Bash, Write]
---

# Skill: visual-check

Did anything change on screen? Playwright compares each route with its committed picture in every language, theme and width. "Looks the same" without a compared file is not a check.

## Run

1. Server up (`dev-server-start`) or a built preview; never production. `Executable doesn't exist` means the browser is missing: `npx playwright install chromium`, then go on.
2. Sign in when the route needs it (below) and prove the page is the right one.
3. The matrix, per route: every declared language (right-to-left ones always), light and dark when supported, 375×667, 768×1024, 1280×800.
4. `npx playwright test test/visual/` (`-g 'products'` for one route). Pictures live in `test/visual/baseline/`; the limit is `maxDiffPixelRatio` in the config.
5. Read each difference: `npx playwright show-report`. A change on purpose is recorded with `--update-snapshots` only after the user says so, in a commit that says what moved.

False differences: wait for `document.fonts.ready`, fix the clock (`page.clock.install()`), turn motion off (`reducedMotion: 'reduce'`), fix changing picture addresses.

## Authenticated rendering (non-negotiable for auth-gated surfaces)

A browser with no session gets the login page. Before `goto`, look for a route guard, `requiresAuth` or a redirect. Then: reuse the saved session; else sign in once with test credentials from the environment and save it; else the project's own Playwright sign-in set-up.

### The Playwright-MCP contract (one convention, many consumers)

| Value | Setting |
|---|---|
| Session | `tests/.auth/user.json`: written by the set-up file, named in `use: { storageState }`, and in the MCP's `--storage-state=` |
| Pictures and other output | `.playwright-mcp/` and `test-results/`, both gitignored: nothing to clean, nothing to delete |
| Blocked | `RENDER BLOCKED` stops the run; it is never `SKIPPED (no harness)` |

`verify-with-playwright`, `a11y-scan` and the ui-ux commands (`ui-sweep`, `ui-crawl-fix`, `redesign`, `art-direct`, `add-theme-variant`, `clone-design`, `design-iterate`, `ui-design-sweep`) use these words: change them there in the same edit.

### Turning it on for the first time (this skill owns the scaffold)

Copy `references/auth.setup.ts` to `tests/auth.setup.ts` with the project's login route, three selectors and a marker of the signed-in page; gitignore `tests/.auth/`; add `E2E_EMAIL` and `E2E_PASSWORD` to the gitignored `.env`. The user fills them in, never in chat or in a command. Then, in the Playwright config:

```ts
projects: [
  { name: "setup", testMatch: /.*\.setup\.ts/ },              // without it: "No tests found"
  { name: "chromium", dependencies: ["setup"],
    use: { ...devices["Desktop Chrome"], storageState: "tests/.auth/user.json" } },   // inside `use`, or every test is signed out
]
```

`npx playwright test --project=setup` writes the session. A project with its own set-up file may not load `.env`: add the loader to theirs. `--storage-state` works with `--isolated`. An expired session looks like none: run the set-up again.

## Blocked render = HARD HALT (never a valid screenshot, never a silent SKIP)

After every `goto`, look for something only that page shows. Missing, or a password field, or an address with `/login` or `/auth`: stop with `RENDER BLOCKED — landed on <login/redirect>, surface not verified; establish an authenticated session (storageState / login step) and re-run`. The frame may be kept as `*-blocked.png`; it is never a pass and never a baseline.

## Output

One row per combination: `PASS|FAIL  <route>  <language>  <theme>  <width>  no diff|<n>% (<what moved>)`, and for a failure the baseline, the new picture and the difference file. Every combination has a row. The first run only records: it never says PASS.

## Baseline registration

Register the committed screenshot baselines in the behavioural-baseline registry (`.claude/baselines/main/manifest.json`) as kind `visual`, one entry per route group:

```bash
bash .claude/scripts/baseline-capture.sh register --id=visual-dashboard --kind=visual \
  --engine=frontend/visual-check --scope='src/pages/dashboard/**,src/components/**,src/styles/**,tailwind.config.*' \
  --command='npx playwright test test/visual/ -g dashboard' \
  --artifact=test/visual/baseline --compare=exit --cadence=nightly --no-capture
```

- `--compare=exit` hands the comparison to Playwright: exit 0 means `toHaveScreenshot` matched the committed baselines. `--artifact` is the directory this suite already commits (`test/visual/baseline/` here, `<spec>-snapshots/` under Playwright's default path template), never a copy. `--no-capture` leaves it alone.
- **Cadence.** Captured nightly and at P5 for the routes a run touches. Compared in CI by `behavior-diff.py --gate=G14 --ci`; visual is not a quick kind, so it does not run at Stop.
- A route that changes on purpose is declared by an acceptance criterion, `changes_baseline: ["visual-dashboard"]`, or a pattern over its baseline files. `--update-snapshots` is never the fix: a re-recorded baseline with no criterion naming it fails `test-integrity.py` (`undeclared-baseline-rewrite`), and the halt above still applies.

Neighbours: `verify-with-playwright` (does it work?), `a11y-scan` (the same pages, by rule), `component-playground` (one component alone).
