---
name: a11y-scan
description: "Use when asked to check accessibility on the running app, or to add or trust an axe check in CI: runs axe with real pages, dialogs open, both themes and phone width, then keyboard walk, contrast, target size, 320 px reflow, and proves the check can fail."
kind: skill
pack: frontend
allowed-tools: [Read, Grep, Glob, Bash, Write]
---

# Skill: a11y-scan

The rendered half of WCAG 2.2 AA: what only a browser shows. `a11y-code-scan` reads the source first; its open questions are settled here.

## Run

1. Build for production and serve it (`dev-server-start`). A dev server adds markup of its own.
2. Sign in once through the project's saved session. Open one page that needs sign-in and prove it is not the login page.
3. `bash scripts/a11y-scan.sh <repo-root>` from this skill's folder lists the test set-up, what opens a menu or dialog, layers that stay on screen, zoom locks and weakened checks. Without a shell, search for `AxeBuilder`,
   `disableRules`, `testMatch`, `aria-haspopup`, `user-scalable`.
4. Copy `scripts/a11y-probes.ts` and `scripts/a11y-cells.spec.ts` into the project's test folder, named to its `testMatch`, with its own routes. A caller that may not write uses a scratch folder and
   `npx --no playwright test -c <scratch>`. Never edit product code.
5. A cell is route × state × theme × width (1280 and 375) × language when a second script ships. `reach()` proves the page, theme and language before anything is measured.

Nothing can render: every class is `blocked (no harness)`. A login page, wrong theme or wrong language: `RENDER BLOCKED`, that cell stops and is never clean.

A result is a fault when the cell is real, a person can reach the state, the rule or probe failed there, and the node leads to a source line. One wrapper is one finding, however many pages show it.

## The axe recipe

`axeAt()` in `scripts/a11y-probes.ts` is the only axe call of the pack: one `.options({ runOnly, rules })` object with `wcag2a, wcag2aa, wcag21a, wcag21aa, wcag22aa`. A later `.withTags()`, `.options()` or `.disableRules()` drops the earlier one,
and without `wcag22aa` target size never runs. Read `incomplete` as well as `violations`: each is a row for a person. The experimental tags run once per route, apart, and never block.

**Gate:** no new serious or critical violation (rule × node) against the stored baseline, per cell. A baseline is written only when someone asks for it.

## Classes

Severity: axe critical or serious is high, moderate medium, minor low; critical when it blocks the only way to act, sign in or pay.

### 1. The axe floor in every cell
Names, labels, structure, `lang`, ARIA, zoom, autocomplete. `bypass`, `video-caption` and `no-autoplay-audio` go to a person. A page with no heading, landmark or label that returns nothing was not scanned. Proof: V88, V94, V97.

### 2. What only an opened surface shows
`openSurfaces()` opens every menu, dialog, tab and combobox. Beyond axe: the surface has a name, focus went in and came back, Tab stays in a dialog and leaves a menu, `aria-expanded` changed. Print for each route
`interactive surfaces: N found / M opened / K unreachable`; an unreachable one is a candidate. Proof: V90.

### 3. Contrast in each theme (1.4.3, 1.4.11)
axe reads text only; `contrastOf()` reads borders, rings and switches (3:1). A picture or gradient behind text goes to a person. Exempt: disabled, decoration, logos; a placeholder is not. If one language's count of tested nodes falls away,
that language is `blocked`. Proof: V101.

### 4. The keyboard walk (2.1.1, 2.1.2, 2.4.3, 2.4.7, 2.4.11)
`tabWalk()` with banners shown: every control is reached, none traps, each shows a change on focus (again in forced colours), none is fully covered by a fixed layer. Critical for a trap or an only way that cannot be reached. Proof: V87, V89, V91.

### 5. Target size (2.5.8)
axe decides 24×24 with its spacing exception. 44 px is the house target: checked only when the project declares it, never reported as AA. Medium; high on the main action on a phone. Proof: V102.

### 6. Small screens, zoom, text spacing, orientation (1.4.10, 1.4.4, 1.4.12, 1.3.4)
`reflow()` at 320 px (tables, code and maps may scroll), `textSpacing()`, then the script's group 6: zoom locked, no `lang`, a locked orientation are proven by source. High for a zoom lock or an important form; else medium. Proof: V103.

### 7. A check that cannot fail
The script's group 7: broad `disableRules`, `.exclude('main')`, `includedImpacts`, `violations` read and `incomplete` never, `a11y.test: 'todo'` in Storybook, no `wcag22aa`, contrast tested only in jsdom, a Lighthouse score used as the check. Safe: another job covers it, or a written reason.
High: it approves every later fault. Proof: add one unnamed button; the project's own command must fail (V104).

## Report

One line per finding, opening with the source `path:line`: the §, WCAG number, cell, rule or probe, node count, proof, fix in the project's component. A fix holds when the same check passes, the count falls, and no new rule
appears. Not run: `Unconfirmed`, with the test. Precedents: `precedents/ui.md` § 11-34, § 49-58.

Close with all seven classes: `checked (k → m)`, `N/A (<why>)`, `blocked (no harness)`, `blocked (RENDER BLOCKED: <cell>)` or `Live, unreviewed (n)`; then "Automated floor only: no screen reader, zoom or content pass was done." Never write "accessible", "compliant" or
"no issues".

Never fix by hiding: `disableRules`, `.exclude`, `aria-hidden`, a lower threshold, a deleted test.

Neighbours: `ui-state-scan` (ui-ux) gives the error and empty states; `motion-audit` (ui-ux) movement; `mobile-a11y-scan` (mobile) native screens. `@ux-reviewer` (ui-ux) judges when installed, else `@accessibility-auditor`.
