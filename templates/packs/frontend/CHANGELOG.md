# frontend pack — changelog

Release history for `templates/packs/frontend/`, newest first.

Hard rule **A27** requires every pack source to ship `_version.json` + `CHANGELOG.md`.
`_version.json` holds the machine-readable stamp (`version`, `released`, `min_setup_command`,
`deprecated`) plus a one-line `summary` of the current release; this file holds the prose record. It
was previously the `changelog` object inside `_version.json` — history buried in JSON string
literals, neither diffable nor greppable. Every entry below is reproduced verbatim; nothing was
condensed.

The 1.12.2 entry also carries a **Release narrative**: the `_version.json` `summary` string held a
second, independent telling of the release that had grown well past a one-line stamp. It is
preserved below verbatim and unabridged; `summary` now carries a single line for the current
version.

## 4.3.0 — 2026-12-31

The large audit gives the data layer and the public pages to their specialists.

- `commands/frontend-audit`: over 60 files, the shared data layer goes to `data-flow-auditor` and the public pages to `technical-seo`; no command called either.
- `agents/ui-reviewer`: a field the contract made optional or null is followed into every default and total over it.

## 4.2.2 — 2026-12-31

- `verify-with-playwright`: `play.mjs` measures what a page draws wrong and says it with each act (`drawn.mjs`: cut, out of its box, past its frame, broken over two lines, an empty box). An expert tester had looked at a picture of a table 29px past its frame and passed it; the measure names it in a second.

## 4.2.1 — 2026-12-30

- Changed: `/add-page` lays a page out by `compose-a-screen.md`: the siblings give the parts, the job gives the arrangement.

## 4.2.0 — 2026-12-30

`verify-with-playwright` ships `scripts/play.mjs`: a headless browser that stays open between commands, with several people signed in at once. After each act it says what the page changed, what was sent and what failed. A walk needs a script; free play did not have a tool.

## 4.1.1 — 2026-12-30

The scripts run on Windows (Git Bash) as on macOS and Linux. They find a `python3` that runs, read and write UTF-8, and end their lines with LF.

## 4.1.0 — 2026-12-29

Every page holds what a strong model does not know: the goal, the limits and the facts, shorter than before. 40,481 words before, 34,417 now.

- Rewritten: `STACK`, `_authoring-standard`, `_essentials`, `_topics`, `agents/accessibility-auditor`, `agents/api-contract-sentry`, `agents/data-flow-auditor`, `agents/i18n-auditor`, `agents/technical-seo`, `agents/ui-architect`, `agents/ui-reviewer`, `ai-patterns/auth-session-client`, `ai-patterns/code-splitting`, `ai-patterns/data-fetching`, `ai-patterns/error-boundaries`, `ai-patterns/forms`, `ai-patterns/i18n`, `ai-patterns/list-virtualization`, `ai-patterns/realtime-client`, `ai-patterns/rendering-strategy`, `ai-patterns/ssr-safety`, `commands/add-component`, `commands/add-crud-page`, `commands/add-page`, `commands/frontend-audit`, `commands/frontend-fix`, `commands/refactor`, `commands/setup-storybook`, `lenses/a11y`, `lenses/review-frontend`, `references/angular`, `references/nextjs`, `references/nuxt`, `references/react`, `references/svelte`, `references/vue`, `rules/frontend-principles`, `rules/i18n`, `rules/migration-frontend`, `skills/a11y-code-scan`, `skills/a11y-scan`, `skills/bundle-analyze`, `skills/client-data-scan`, `skills/component-playground`, `skills/critical-path-scan`, `skills/dev-server-start`, `skills/font-optimization`, `skills/i18n-scan`, `skills/image-optimization`, `skills/lcp-audit`, `skills/lighthouse-ci`, `skills/render-correctness-scan`, `skills/routing-scan`, `skills/routing-scan/references/between-pages`, `skills/seo-audit`, `skills/ssr-audit`, `skills/streaming-ssr`, `skills/verify-with-playwright`, `skills/visual-check`.

## 4.0.0 — 2026-12-28

- Removed: `skills/navigation-speed`. Its prefetch table and classes are `routing-scan` N1 to N8, in `references/between-pages.md`; its script is `scripts/between-pages.sh`.
  "A page change nobody hears" stays with `a11y-code-scan` §5, where it was already.

Installs that hold the removed name: `/setup-project --refresh` moves an unedited copy to `.claude/backups/retired-skills/` and leaves a redirect for one release;
an edited copy is kept and reported.

## 3.0.1 — 2026-12-24

Every page read whole against the scripts, the other pages and a real project; wrong commands, dead links and examples that could not work are fixed.

- Changed: `commands/add-page`, `commands/refactor`, `skills/i18n-scan/scripts/catalog-parity.py`, `skills/lighthouse-ci`, `skills/navigation-speed`.

## 3.0.0 — 2026-12-23

Long pages were not read whole, and a plain request often found as much. The method is now short and reads first.

- `/frontend-audit` reads every screen whole, notes what is wrong, then compares pairs that must agree: keys written and read, language files, server and first render.
- Search patterns moved into each skill's `scripts/`; stack tables into `references/`.

## 2.6.0 — 2026-12-22

- `@accessibility-auditor`: under a card run with ui-ux installed, `@ux-reviewer` is the a11y reviewer
  and its stamp holds the area (`card-run-record.md` § 5); without ui-ux this agent is, with its findings
  object.

## 2.5.0 — 2026-12-21

- **askPolicy.** The pack's "asks the user / STOPS and asks" lead-ins now name the project's `askPolicy` (`templates/snippets/ask-policy.md`): it decides which of the listed points are asked, and when — at the start, or parked with their piece mid-run. Each line keeps the decision it is about; what that snippet's § 6 reserves (data deleted, production, money moved, a live migration, a one-way door) is asked under any policy.
- **askPolicy, review round.** Mid-run technical stops in this pack (a first-of-its-kind shape, a gap-count halt, a name collision, an undetectable field) now follow the policy: asked under `technical: ask`, decided from the documented default and listed under `technical: decide`; a § 6 item (data deleted, production, money, a live migration, a one-way door, a target that may be production) is asked under any policy.

## 2.4.1 — 2026-12-21

- **`/refactor` under `/task`:** the pack overlay cites [`card-run-record.md`](../../snippets/card-run-record.md) like `/fix-bug` and `/enhance-ui` do, so a card routed to this copy writes its run record. Without it `/task` stopped every refactor card as a stale install, and a refresh installed a copy that still failed.

## 2.4.0 — 2026-12-21

- **Reviewers end with their findings object under a run record:** `@ui-reviewer`, `@i18n-auditor` and `@accessibility-auditor`: each one's own `## Output` now says that a brief naming a `run_id` (a `/task` card) is answered with one `refract/findings/v1` object last in the final message (lens `ui / i18n / a11y`), and the `_examples/` fallback carries the same clause. A brief that forgot to ask for it used to get markdown, which `persist-review.sh` ignored in silence and the card's check then refused as "no stamp"; now the hook records "returned no findings object — dispatch it again".

## 2.3.1 — 2026-12-20

- **`/add-crud-page` names the wider WEB-6:** every refusal the screen makes before a write is a server refusal too.
- **Routing descriptions:** every agent description in this pack now says when to use the agent AND when not to, naming the agent or command that owns the neighbouring ask (`Not for … (@other)`). The harness picks an agent by its description alone; a description that only said what the agent does let two agents claim one ask. `lint-description-budget.sh` § AGENT ROUTING now fails an agent description with no when-not clause, or an unquoted one YAML would cut.
- **Fallbacks carry the source's `tools:` and `description:`:** the `_examples/` copy of each agent — installed verbatim when extraction has no signal — had no `tools:` line (so the installed agent held every tool, Write and Edit included) or an older description. Both lines now equal the source's, and `validate-pack-consistency.sh` 8b FRONTMATTER-LOSS fails a fallback whose `tools:` or `description:` differs from its source.

## 2.3.0 — 2026-12-10

- **`@ui-reviewer`:** reads the requirement list (every door, portal and role); the project's own UI rules outrank the checklist; a data-dependent verdict with no walk of the running app is `UNVERIFIED in a real flow`.
- **`verify-with-playwright`:** reads the spec first; every line that reaches a screen is a flow of its own, walked as each role it names; a line no screen serves is `MISSING`, and the report lists every line.
- **`@ui-architect`:** reads the task, its § 2b table and `requirements.md`, designs into every place the thing appears, and returns a `Requirement map`.
- **Installed paths:** pack-source paths in this pack's files (`<pack>/rules/x.md`, `ai-patterns/x.md`) now read as the project sees them (`.claude/rules/x.md`, `ai/patterns/x.md`), so a citation resolves after install. `lint-pack-source-paths.py` keeps it so.

## 2.2.3 — 2026-11-28

**`/add-component` declares what it builds.** It records the component, as a `wrapper` row in the same commit
(`templates/snippets/decide-before-change.md` § 10): its entry in `.claude/_extracted-idioms.md`, ending
`[declared: ai/declared-idioms.md]`, and its row in `ai/declared-idioms.md`. Without the row, the next `/setup-project` run dropped the new unit below the three-user threshold,
and the row that had halted for it halted again.

## 2.2.2 — 2026-11-02

- **`api-contract-sentry` (agent + example) runs on ripgrep 14.** `--type vue` is built in from ripgrep 15 only; ripgrep 14.1.0 — what `apt install ripgrep` gives on Ubuntu 24.04 — exits 2 with `unrecognized file type: vue`, and the field-usage grep reads as "no callers". It now declares the type first: `--type-add 'vue:*.vue' --type vue --type ts`, which is a no-op on 15. Found when CI first installed rg and `lint-rg-parses.sh` stopped skipping.

## 2.2.1 — 2026-10-19

- **a11y fallback (Phase 6 OD-7).** `detect-tracks.sh` now selects ui-ux whenever frontend is selected (a post-condition with a test over every stack-conformance fixture). `_essentials.md` records where the a11y review lives before and after the `accessibility-auditor` → `ux-reviewer` merge, and the code-reviewer fallback when ui-ux is deselected.
- `api-contract-sentry` and `data-flow-auditor` example traces no longer quote a benchmark fixture's seeded file and line.

## 2.2.0 — 2026-10-18

- **`catalog-parity.py --v1=<laravel-root>`**: reads `lang/` and `resources/lang/` (`<locale>/**/*.php` arrays, `<locale>.json`); findings `v1-plural-forms` (a V1 pipe plural whose V2 key lacks a CLDR category — Arabic needs all six), `v1-plural-lost`, `v1-placeholder` (`:name` vs `{{name}}`); candidates `v1-plural-range`, `v1-pipe-text`, `v1-unmapped`.

## 2.1.0 — 2026-10-15

**Detector fixes from a read-only audit of a real NestJS + React monorepo.** Each request was reproduced on that repo and on every `benchmarks/fixtures/*`, fixed, and re-measured; no seeded fixture hit was lost.

- `frontend-audit` F6 greps pass `--hidden` (`.storybook/` and `.auth/` were invisible: 1→3 harness files).
- `a11y-scan`: grep 6 reads `*manifest*.json` (0→5 orientation locks); 7c `-U` reads a multi-line `a11y: { test: 'error' }`; new 7d flags AxeBuilder/`axe.run` files that never read `incomplete`.
- `a11y-code-scan`: new 2f orphan `<label>` (14 hits, 11 real), 2g ids built from label text, 13b `TooltipTrigger`/`HoverCardTrigger asChild` on a non-focusable host (9/9 real); 2a trigger/link list with an `asChild aria-label` mark; 3a `outline(?:-style)?`; 11b multi-line and type-aware; 6a follows one import hop to a live region; lint lane names `eslint-plugin-jsx-a11y-x`.
- `render-correctness-scan` reads the workspace-root manifest; 3a counts `k|n|j` only as the second `.map` parameter; 3a′ sees `onRemove(i)`, `.filter((_, j) => j !== i)` and row components.
- `client-data-scan`: 1c resolves query hooks per function (0→5); 1b `mutateAsync` loops + 1b′ fan-out helpers; 4a per `useMutation` block (10 files → 94 blocks); new 4d multi-request `mutationFn` with no `onSettled`.
- `routing-scan`: test-data excluded (3a 11→0); 3b `params` only in route files; new 1d navigation wired through props and column factories.
- `seo-audit`: router-table SPA lane takes routes from routing 0b (1a 269→0); `document.title =`; canonical only from `rel`/alternates/SEO components (5→0); new 0d crawler user-agent rewrites at the edge.
- `i18n-scan`: `catalog-parity.py` credits constant-prefix template keys (unused 509→314), adds `placeholder-token` and `untranslated-slot` candidates (self-test +7); new 1g English labels in TS label maps; isolation wrappers detected (`<Ltr>`); 10b error→text helpers.
- Performance skills: lcp hero marker only in class/id/alt/data values with `(?<!object-)(?<!bg-)cover` and CSS-variable backgrounds; image §3a Tailwind sizing; navigation `io(` and `focus({preventScroll})`; critical-path 1b reads `.ts` print templates; fonts skip `local()`-only faces; bundle 4a walks the web importer's production closure; §5 no-install fallback and budget unit.
- Precedents `ui.md` § 102–107.

## 2.0.2 — 2026-10-10

**rg-glob-order: `a11y-scan` lists include globs before its exclusions.** The `T` array now names its include before `!.git/**`, and grep 7b puts `-g '*.{md,sh}'` ahead of `T`. ripgrep's last matching glob wins, so a `.md`/`.sh` file in `locales/` and a `.json`/`.yml` file in a root `.git/` were re-included. Measured 2026-10-10 on rg 15.2.0: `a11y-states` and `frontend-correctness` both print the same lines before and after (36 and 3). On planted copies the totals drop from 42 to 36 and from 9 to 3, and a root-level app with planted `.git/` files drops from 30 to 25. Every line that disappeared came from an excluded tree.

## 2.0.1 — 2026-10-10

**Agent contracts and merged citations.**

- `@api-contract-sentry` and `@ui-architect` carry a `## Contract` block (role, inputs, output, status, next), and their `_examples/` show it; `lint-agent-contract.sh` now lists frontend as a pack whose agents must have one.
- `/frontend-fix` and the detectors (`bundle-analyze`, `client-data-scan`, `critical-path-scan`, `i18n-scan`, `lighthouse-ci`, `render-correctness-scan`, `routing-scan`, `seo-audit`, `ssr-audit`) cite the merged `proof-oracles.md` variants V113–V188, `precedents/ui.md` and `precedents/seo.md` instead of draft or inline copies, and the `THR-WEB-BUNDLE` / `THR-LHCI` thresholds by id.

## 2.0.0 — 2026-10-10

**The frontend pack became a set of detectors with one audit and one fix loop (Track A batch 3).** Before this release the pack had prose patterns, one broken SSR table and two single-agent audits that judged their own findings. Now every UI defect class has one owning skill with a one-script pre-flight, a class-coverage block, a refute step and a failing-first oracle. Two commands dispatch them all and close what they find. Major version: `/a11y-audit` and `/i18n-audit` are no longer standalone audits; they are presets of `/frontend-audit`.

New detectors (`skills/`):
- `render-correctness-scan` — React and Compiler rules, effect cleanup and SPA memory growth (bundle-perf X1a), keys and identity, reactivity loss, controlled ↔ uncontrolled.
- `critical-path-scan` — render-blocking `<head>` (bundle-perf L2), third parties on the critical path (I3), late-inserted layout shift (X1b), with Lighthouse 12.6.1 / 13 ids side by side.
- `client-data-scan` — waterfalls and N requests (bundle-perf W1) … server state copied into a client store; it owns optimistic rollback (§5).
- `routing-scan` — click navigation on a non-link, URL state, params, soft 404, redirect loop, protected flash, `useSearchParams` without Suspense, navigation race.
- `i18n-scan` with `scripts/catalog-parity.py` — eleven classes from hard-coded copy to bidi isolation, and a catalog script for parity, unused and undefined keys.
- `a11y-code-scan` — static WCAG 2.2 AA, §1–§14.

Rewritten in place, with their § numbers and cited headings kept: `ssr-audit` (the broken per-stack table is replaced by one fenced script; `§ Client-boundary cost` is unchanged), `bundle-analyze` (§6 legacy targets and §7 dev-only build code take bundle-perf's interim lanes P4/P5), `a11y-scan` (rendered WCAG per route × state × theme, gate integrity; it owns the static riders — zoom lock, `<html lang>`, orientation lock — as grep 6), and `seo-audit` with the `scripts/seo-head.py` oracle (server HTML of a production build, two user agents, robots and sitemap). `lighthouse-ci`, `lcp-audit`, `image-optimization`, `font-optimization`, `streaming-ssr`, `navigation-speed`, `visual-check`, `verify-with-playwright` and `dev-server-start` gained pre-flights and Lighthouse 13 ids.

Agents: `@accessibility-auditor` is the WCAG judge only when the ui-ux pack is absent (`@ux-reviewer` owns WCAG otherwise); `@data-flow-auditor`, `@ui-reviewer`, `@i18n-auditor` and `@technical-seo` are lenses that judge and rank their detectors' rows and never re-grep them.

Commands: `/frontend-audit` (read-only; class ledger, production bar, three-state verdict) and `/frontend-fix` (re-verify, failing-first oracle at the route-state, strict decrease, re-detect). `/a11y-audit` is `/frontend-audit --classes=a11y`; `/i18n-audit` is `--classes=i18n`.

Integration (2026-10-10):
- `/frontend-audit` dispatches `chart-encoding-audit` (ui-ux, when installed) as a new `charts` ledger row; the SSR row names `@ui-reviewer` as judge; `--classes=seo` needs a production build per UI root. `/frontend-fix` gains SEO (`seo-head.py`, failing before the fix) and Chart encoding oracle rows.
- Fixture gaps closed (benchmarks `a11y-states` and `frontend-correctness`, IR-6…IR-15): `client-data-scan` 1b sees a loop that destructures its result, 2a drops multi-line `queryFn` bodies, 6a no longer reads `(await …)` as a fetcher argument; `routing-scan` 7a checks JSX ancestry under `<Suspense>`, 4c ignores a leading `[locale]` segment; `ssr-audit`'s gate narrows `ROOTS` to SSR roots, 4f skips Vue `<script setup>` state, 3b filters paths in a second stage; `bundle-analyze` 6a matches scoped names (`@vitejs/plugin-legacy`); `catalog-parity.py` scopes declared locales per app. Both fixtures now print every seed their owners own (66/66, and 76/82 with the rest rendered-only or read-only by design).
- `a11y-code-scan` dropped its rider grep 0d (now only `a11y-scan` grep 6, so one site is reported once) and names `routing-scan` §1 and `mobile-a11y-scan` as the neighbouring owners.
- `ai-patterns/i18n.md`, `rules/i18n.md`, `_examples/i18n.md`: detection is `i18n-scan`, judged by `@i18n-auditor`; `/i18n-audit` no longer "owns the extractor pass".
- `references/react.md` and `nuxt.md` name the performance pack's `web-vitals-field` and `inp-responsiveness` by installed name, not by pack source path. `_authoring-standard.md` lists the new scanners.
- Deleted `_examples/seo-audit.md`, `ssr-audit.md`, `a11y-audit.md`, `i18n-audit.md` and `i18n-auditor.md`: each described a retired shape (the broken SSR greps, the single-agent audits). Their `_topics.md` fallbacks are the sources themselves. The greenfield boundary-loss budget was re-recorded at 11 (from 15).

## 1.19.0 — 2026-10-05

**visual-check and lighthouse-ci register as behavioural baselines (architecture proposal §7, Phase 5).**

`skills/visual-check/SKILL.md` gains `## Baseline registration`: kind `visual`, `--compare=exit` (Playwright `toHaveScreenshot` against the committed baseline directory, registered in place with `--no-capture`), cadence `nightly`, plus P5 for the routes a run touches, compared in CI by G14. A route that changes on purpose is declared by an acceptance criterion's `changes_baseline`. `--update-snapshots` is never the fix: an undeclared re-record fails `test-integrity.py`. `skills/lighthouse-ci/SKILL.md` gains the same section: kind `performance`, `--compare=perf`, one metric per run (LCP ms, or the score with `--higher-is-better`), samples in `.claude/baselines/main/`, gate G4 via `perf-compare.py` with base and head interleaved and ≥10 runs a side. `TOO-NOISY` is a refusal, not a pass. A G4 regression is not explained by `changes_baseline` (G14 only) and needs a human waiver. No other frontend file changed.

## 1.18.0 — 2026-10-05

**The pack's `/add-feature` became a lane of the one delivery run (architecture proposal Phase 4).**

`commands/add-feature.md` is now a thin lane preset (installed as `/add-feature.frontend`) that hands the ask to the delivery pack's cross-stack `/add-feature` with `--lane=frontend`. The frontend procedure was CUT, not rewritten, into `delivery/skills/lane-frontend/SKILL.md` (premise, invariants, intent / prior-art / data-sensitivity gates — the last now promotes the run to T3 —, the UI design slice, generate rules, the lens set by tier, nav-speed / SEO / a11y / i18n validation, spec conformance); the tier table, acceptance contract, verdict and output now live once in the orchestrator. Leaf commands are unchanged.

## 1.17.1 — 2026-10-02

**A missing reviewer no longer turns into the builder reviewing itself.** `/add-feature` and
`/add-component` told the builder, when a named agent, command or skill was not installed, to
"perform that review inline" and label the lane `graded inline (<pack> absent)` — the theme lane
(`@design-system-guardian` absent) and the a11y / i18n / security / web-vitals checks included.
The agent that wrote the change graded it and the label read as coverage.

Now (`commands/add-feature.md` × 3 lines, `commands/add-component.md`, `_examples/add-component.md`)
the lane is reported `UNREVIEWED(<axis>) — <name> not installed (<pack> pack)` and the run ends
**INCOMPLETE**, naming `/setup-project --include=<pack>`. The INP budget lines keep
`inp: graded inline (performance pack absent)`: that is the builder applying a pattern to its own
handler, not a dispatched review. `scripts/lint-self-review.sh` fails the build if the old
phrasing returns.

## 1.17.0 — 2026-09-30

**`/setup-storybook` — Storybook with the MCP addon, installed or brought up to date.** CREATE
installs Storybook, `addon-mcp` and the app's providers and writes a story per shared component;
UPDATE, on a repo that already has `.storybook/`, says so and writes stories only for the
components that have none. Every rule in it was measured by doing the job by hand first on a
React 19 + Vite + Tailwind 4 monorepo: 88 components, 584 stories, a 10,000-test unit suite.

What the manual run found, each now a step or a halt in the command:
- `storybook init` rewrote the whole eslint config, put a browser project in the default
  `test` script, and added `@chromatic-com/storybook` at `"latest"`. The command cuts all three
  back (§ Installer cleanup).
- The MCP `test-run` tool and Storybook's test panel only find the story project in the DEFAULT
  vitest config; a separate config failed with "No projects matched the filter".
- `docs-show` rewrote every story's import to the app's package name (`from '@scope/web'`),
  which does not resolve. The fix is a JSDoc `@import` tag on the component, pointing at the path
  app code uses most. Four of 93 first-pass tags pointed at the defining file instead of the
  barrel the app imports from; counting the call sites is now the rule.
- The stories passed in Chromium but failed five of the repo's own static gates (duplicate
  component names, a copied function body, an icon-only button labelled through `args`, a
  required prop hidden in a spread, a banned API name). Validation now runs the FULL unit suite,
  and § Story hygiene tells the story, not the gate, to change.
- `staticDirs` was missing, so self-hosted fonts 404'd in every story.

`component-playground` and `/add-component` link to the command, and `/add-component`'s story
step now carries the `@import` tag.

## 1.16.1 — 2026-08-23

**Two agent fallbacks shipped with no sibling boundary at all.**
`_examples/api-contract-sentry.md` ended at `## Forbidden` and `_examples/i18n-auditor.md` at
`## Hard rules`, while both sources carry `### Sibling agents in frontend pack` **and**
`### Cross-pack boundary`. A project receiving either agent could not tell what it does *not* own —
which for `api-contract-sentry` means the backend pack owns the contract itself and this agent is a
pure consumer, and for `i18n-auditor` means the error-`code` vocabulary is unreadable from the
frontend alone (report it `partial`, never as full coverage). Both fallbacks now carry a `## Related`
with a compressed `**Boundary:**` / `**Cross-pack boundary:**` pair plus the pattern and skill
pointers.

`validate-pack-consistency.sh` check 8b gained `BOUNDARY-LOSS` (agents only) to hold this: the block
retains at 96% across all 77 agent sources, so it clears the gate's published ≥85% band — it was
missing only because the band derivation reads source **H2s** and 70+ of those sources write it as
an H3. Matched as a block, so a fallback that compresses `### Sibling agents in frontend pack` into
a one-line `- **Boundary:**` bullet still satisfies it.
(Widened on the same day to also accept an *unbolded* `- Boundary: …` line: the bold run had been
mandatory, so the identical sentence written without asterisks FAILed with a message that named no
formatting requirement. Agent findings stayed at 0.)

**`add-component` and `add-crud-page` closed their Output block on a bare `Status: COMPLETE`.**
Both are listed in `_essentials.md`, so both are minimal-mode artifacts every greenfield project
receives, and both have real gates upstream of that line — the per-row `lcp` / `inp` / `image` /
observability sign-off in `add-component`'s Phase 6, the sibling-shape halt and delete-dependency
check in `add-crud-page`'s. Neither gate reached the printed close, which stamped done
unconditionally. Both now close on `Status: COMPLETE | INCOMPLETE` naming what has to be MET, in the
source and in the `_examples/` twin.

## 1.16.0 — 2026-08-22

**Outcome pass, not a correctness pass.** The previous sweeps asked whether these artifacts were *right*.
This one asked whether a developer who RUNS them gets a good result, and repaired the five where the answer
was no. Every fix follows one principle: give the artifact back the decision it was handing to the user.

**`commands/add-crud-page.md` — the walk that shipped a PCI-exposing form.** Followed literally on "saved
payment methods on an existing admin dashboard", the command's only stop-gate was shape: *wizard, kanban,
drag-drop*. Saved payment methods are none of those, so the gate did not fire, and Phase 4's "form with the
same library used elsewhere" scaffolded a card-number field bound to the repo's validation schema — then
reported `Status: COMPLETE`. Three additions:

- **A data-sensitivity gate in Phase 1, ranked above the shape gate.** Credential / payment instrument /
  government identifier / health record / third-party token, asked field-by-field against the DTO rather than
  inferred from the entity name. It does not ask, it **refuses**: create goes through the provider's hosted or
  tokenised primitive, edit is restricted to the non-sensitive subset (a sensitive value is re-tokenised, never
  patched), the field is never a column / filter / fixture / log line / analytics property, and delete revokes
  at the provider first. No provider primitive in the project → HALT to `/add-feature`, which owns integrations.
  The tier table promotes such an entity to heavy.
- **A sibling census with a conflict tie-break.** The premise said "siblings are the truth" in the plural while
  the ask-list said "no sibling exists", leaving `n=1` in a hole where line 107's `gap_count_in != gap_count_closed`
  hard rule could not be computed — and an uncomputable hard rule reads as a pass. Four modes now: `ask` (0,
  halt declared not-evaluated), `mirror-single` (1, evaluated and labelled), `mirror` (≥2 agreeing),
  `mirror-newest` (≥2 disagreeing → most recently modified wins **per axis**, `git log -1 --format=%cI`, and the
  divergence is reported rather than silently resolved).
- **A cross-row action class in the store contract.** Five verbs (`list/getOne/create/update/remove`) asserted
  that CRUD is five verbs; `setDefault` — the most-used action on this exact surface — has no slot. Cross-row
  exclusivity is now a Phase 1 question and a Phase 4 contract: one user action changes two rows, so it lives on
  the slice and settles both. Delete likewise gained a dependent check: a row funding an active subscription is a
  refused delete, not a confirmable one.

Also genericised the six halts that named Vue/PrimeVue idioms (`useCrud`, `BaseCrudService`, `<CrudPaginator>`,
`onActivated`, `:show-delete="false"`) — `audit-stack-leakage.sh` matches framework tokens, not project-idiom
names, so those were invisible to the gate while `_examples/add-crud-page.md` had already genericised every one.
The fallback was the better artifact; the source now matches it.

**`commands/add-feature.md` — the security lane was structurally unreachable.** § Standard inputs named
`@security-auditor` "if auth/payment in scope", but the tier table promoted to heavy only on shape triggers, so a
sibling-mirroring payment form was trivial-tier and never reached the lane that exists for it. The
data-sensitivity gate is lifted out of the spec-driven branch and made unconditional in Phase 1; firing it
promotes the tier on **data** grounds, which is what makes the lane reachable.

**`skills/dev-server-start/SKILL.md` — nothing chose the project root.** The hard rule demanded a verified
`package.json` at `PROJECT_ROOT`; no procedure step selected one, and "monorepo" / "workspace" / "turbo" appeared
nowhere in the pack. In a pnpm/turbo workspace the root `dev` is `turbo dev`, which starts N servers; step 2's
single-port precedence picked 3000 and step 5 declared ready on whichever app bound it first — silently
poisoning `verify-with-playwright`, `a11y-scan`, `visual-check` and `ssr-audit` at once. New **Step 0**: detect
the workspace, detect a fan-out `dev` script, enumerate app members (own `dev` script **and** a framework config),
then take `app_target`, or the sole app member, or **HALT `workspace-target-ambiguous`** listing the candidates.
Package manager still resolves at the workspace root; the launch goes through the workspace runner. The
idempotency probe's body check is now mandatory rather than parenthetical — two members can share a framework
default port, and the sibling answers 200 just as happily.

**`skills/a11y-scan/SKILL.md` — it named its own dominant blind spot and stopped.** Its gotchas said a component
rendered only after interaction is invisible to a scan that never opens it; nothing in the procedure opened
anything. In an admin app that is where the a11y bugs live, so `Critical (0)` on a route with a keyboard-trapping
modal was a true statement about a page nobody uses. New § Interactive surfaces: enumerate triggers from source
**and** from the settled DOM (union — the grep finds what is not yet rendered, the DOM query finds what no source
file spells), open each, re-`analyze()` scoped to the surface via `.include('#id')`, and assert the three things
axe cannot see (focus entered and returned, tab containment, `aria-expanded` flipped). A mandatory report row —
`interactive surfaces: N found / M opened / K unreachable` — is now a halt condition, because a missing row and a
page with no menus are indistinguishable.

**`skills/lighthouse-ci/SKILL.md` — two fixes.** (1) Its Output block and its halt both required a "likely cause
(commit hash / file / chunk)" that no procedure step produced. **Step 7** produces it: the chunk (via
`bundle-analyze`), then the diff since `$BASELINE_SHA` (now required beside the baseline — a baseline with no
commit is unattributable by construction), then bisecting the assertion; all three empty reports
`unattributed` with the range named. (2) **§ Triage routing** makes this skill the pack's performance entry
point. Eight of fourteen skills are perf scanners and no command ran them — the a11y axis has one skill and a
command, i18n has zero skills and a command, performance had eight skills and nothing. This is the only skill
here that *measures*, so it now routes the failed metric to the scanner that fixes it, in order, with a
stop-condition per row and one ranked merge (savings ÷ files touched, not size). Defers to the performance
pack's `/perf-audit` when co-installed.

**`skills/verify-with-playwright/SKILL.md` — the hard part was one sentence, and step 4 was wrong by default.**
"Author the verification flow. Compose a short list of MCP tool calls" is the whole job. Step 2 now derives it:
read the diff, resolve the changed components to routes, and emit **three** lanes — happy path (a success
indicator only reachable after the round-trip), one validation failure (error rendered *and* associated, and no
mutation fired), one unauthorised case (driven at the direct URL, because that is the leak a route guard exists
to stop). A missing lane prints `n/a` with a reason. And the locale bug is fixed outright:
`eval_js("location.assign('/?lang=ar')")` assumed a convention that path-prefix (next-intl), store-based
(vue-i18n) and per-locale-build (Angular) setups do not have, and `location.assign` is a hard reload that logs an
in-memory session out mid-run. Replaced with a four-mechanism detection table, each with its own in-run switch.

**`rules/frontend-principles.md`** gained the one MUST backing the sensitivity gate (values held by reference,
never by value) plus its review-checklist row — per `_authoring-standard.md` §3, a skill or command that enforces
a concern the rule is silent on means the rule is stale.

**`_essentials.md`**: minimal skills are now `visual-check` + `dev-server-start` rather than `visual-check` +
`component-playground`. A verification lane with no server is not a lane; and `component-playground`'s step-0
prior-art halt fires on any repo already shipping Storybook / Histoire / Ladle, which is most repos with a shared
component layer worth probing.

Fallbacks re-cut in the same change (rule: a fallback must not outlive its source's meaning):
`_examples/{add-crud-page,dev-server-start,a11y-scan,lighthouse-ci,verify-with-playwright,frontend-principles}.md`.

**Not done here, and why.** Three structural moves the outcome review ranked — a standalone `/perf-audit` command
in this pack, deleting `component-playground`, and merging `font-optimization` + `image-optimization` — each
change the pack's artifact counts, which `verify-readme-stats.sh`, `verify-pack-matrix.sh` and
`verify-doc-sync.sh` assert against `README.md`, `assets/pack-matrix.svg` and `docs/COMMANDS.md`. Those three
files sit outside this pack. They are carried as integrator requests rather than left half-done: a count change
landed without its docs is a red gate, and a docs edit from inside a pack pass is out of scope.

## 1.15.1 — 2026-08-22

**One anchor that did not exist.** `commands/add-feature.md`'s Signal-aware invariant pointed the inline
theme-lane grading at a `§ tokens` anchor in `rules/frontend-principles.md`, for the case where the
ui-ux pack is absent. That file has no `tokens` section: its headings are Must, Must not,
Should, Review checklist, Enforcement, and the design-token rule is the "Magic spacing/colors" bullet
under **Must not**. The citation now names that section. Found by `scripts/lint-handoffs.sh` once its
section-anchor rule learned to resolve a partial path that is a unique suffix of one repo file.

## 1.15.0 — 2026-08-21

Scope, stated against `git status --porcelain` rather than asserted: `agents/` 4/7, `rules/` 3/3,
`commands/` **7/7**, `skills/` 6/14, `_examples/` **12 of 37 modified and one deleted**, plus
`_topics.md`, `_essentials.md` and `_version.json`. Untouched: `ai-patterns/` 0/10, `references/` 0/6,
`STACK.md`.

**There is no sibling entry, and an earlier draft of this one said there was.** That draft read "this
release number is shared — a sibling pass over `commands/`, `skills/` and the command-side `_examples/`
mirrors lands under the same version and is described in its own entry". No such entry was ever
written. Eighteen files as that sentence was drafted — 7 commands, 6 skills and 5 command/skill
mirrors — shipped under a changelog that positively asserted they were documented somewhere else,
which is worse than an omission: an omission invites a reader to check the diff, and that sentence
tells them not to bother. The work is described below instead, and the counts above are the whole
release. Recorded rather than quietly deleted, because this is the third run in which a pack scope
claim failed against `git diff`.

One item here is new capability — an INP MUST, added because a guard landing in this same release
cites a rule section that did not exist. Two are plain corrections: a pair of unsourced ratios
deleted from command surfaces. One is a deletion: `_examples/refactor.md`, whose job the overlay
already did. Everything else is an artifact that was neither wrong nor missing but **thin,
half-finished, or dispatching into space** — and in three cases a guard that was written down
correctly in one half of a file and contradicted by the other half.

**The cross-pack guard reaches the OUTPUT, not just the Pre-flight.** The two earlier passes put the
canonical guard (bare name · `*(<pack> pack, when co-installed)*` · an explicit `Absent → X, never Y`
branch) on every cross-pack read in the pack's Pre-flight sections. Four places still let the
degraded state die there, which is the failure the guard exists to prevent: an agent that quietly
produces a clean-looking report from a check it never ran.

- `@i18n-auditor`'s report template ended `Patterns consulted: i18n, rtl` — a fixed string. `rtl.md`
  ships in the **ui-ux** pack, and the same file's Pre-flight had just been taught to skip it and
  mark the lane `inline (ui-ux pack absent)`. Every single-pack run printed a pattern name the agent
  had not opened, in the one line whose whole job is to say what it opened. Now a placeholder that
  distinguishes the two states. Fixed in `agents/i18n-auditor.md` and the `_examples/` mirror.
- `@ui-reviewer` § Core Web Vitals cited `ai/patterns/inp-responsiveness.md` and the
  `web-vitals-field` skill bare, mid-checklist, while the same file's Pre-flight (line 19) and
  § Related (lines 313, 324) qualified both. Drift inside one file: a reviewer reads the checklist,
  not the Pre-flight. Both now carry the tag and an absent branch — INP reports `UNKNOWN` rather
  than a lab number relabelled as field.
- `@api-contract-sentry` and `@data-flow-auditor` each state the degraded lane in Pre-flight
  (`derived from spec (backend pack absent)` / `UNVERIFIED (backend pack absent)`) and then had
  **nowhere in the report to put it** — a spec-only run and a backend-informed run rendered
  identically. Added a `Contract source:` line and a `Server-side cache / TTL policy:` coverage row
  respectively, and the same to both `_examples/` fallbacks. The fallbacks matter more than the
  sources here: Phase 4.2 copies an `_examples/` file when extraction has no signal for the topic,
  which is disproportionately the single-pack install the guard was written for.
- `_examples/accessibility-auditor.md` coverage row still read `Reduced motion: <supported/not>`
  where its source had grown `| inline check — ui-ux pack absent`.

**`_topics.md` named two agents that do not exist, and never named a rule that does.**

- `- name: <framework>-architect` / `- name: <framework>-reviewer` were templated names. Eleven
  dispatch mentions across three commands (`add-page`, `add-crud-page`, `add-feature`),
  `_essentials.md`, and both `_examples/` fallbacks all say `ui-architect` / `ui-reviewer`, and
  `validate-pack-consistency.sh` check 5 was reporting both as unregistered.
  Renamed to the canonical names; `extracts_from` / `sections` already do the framework-specific
  authoring, and `agents/ui-reviewer.md` § Related says outright that the framework lens lives
  inside the agent, so there is no per-framework agent to name. Clears both WARNs with no gate edit.
- `rules/i18n.md` — the file holding the Two-Locale Trap, the Ternary Reducer, the Lazy Locale Fork
  and the Stale Empty-Translations Constant — had **no topic entry**, so AUTHOR mode never rewrote it
  in the project's voice; Phase 4.2's deterministic `cp -R` shipped it as a literal copy. Check 5 did
  not catch it because it greps by name only and `- name: i18n` (the *ai-pattern*) satisfied the
  grep. Frontend is the only pack in the repo with a rule and an ai-pattern sharing a stem, so this
  collision hid exactly one artifact. Registered as **`i18n-rules`** — deliberately a different name,
  or the collision persists and the gate stays blind. The rule is load-bearing for the cross-pack
  guard above: `@i18n-auditor`'s ui-ux-absent branch degrades *to* it.
- That registration's reasoning was written as a trailing comment on its own `kind:` line, which
  `scripts/pack-search.py --check` then reads as part of the kind value (`unknown topic kind 'rule
  # above (kind: pattern)…'`). It failed the retrieval-index build while all 18 release gates stayed
  green, because `scripts/test-pack-search.sh` is not one of them. The comment is now whole-line and
  above the entry, and says why, so the next person documenting a topic does not re-break the index
  the same way.

**The rule was silent on one of the three Core Web Vitals, so a guard had nothing to degrade to.**
`@ui-reviewer` and `@ui-architect` both budget INP, and both now say "absent → grade it against
`rules/frontend-principles.md`". `frontend-principles.md` covered LCP and CLS and said nothing about
INP — the very case `_authoring-standard.md` §3 calls a stale rule ("if it enforces a concern the
rule is silent on, the rule is stale — fix it in the same change"). Added one MUST (bounded
per-interaction main-thread work; field-measured or `UNKNOWN`, never a lab proxy relabelled) and one
review-checklist line, in the source rule **and in `_examples/frontend-principles.md`** — the
fallback is what a low-signal install receives, so an anchor that exists only in the source is a
degrade path that dangles exactly where the guard was written to hold.

**Four smaller repairs, each a citation that pointed at nothing.**

- `rules/frontend-principles.md` cited six **skills** as bare `.md` filenames — `navigation-speed.md`,
  `streaming-ssr.md`, `lcp-audit.md`, `image-optimization.md`, `font-optimization.md`,
  `seo-audit.md`. Those paths do not exist; skills live at `skills/<name>/SKILL.md`. Line 33 was
  half-fixed already (`rendering-strategy.md` carried its `(ai-pattern)` tag while `streaming-ssr.md`
  beside it did not). Skills are now named as skills, ai-patterns tagged as ai-patterns throughout.
- `rules/i18n.md`, in its references, pointed at `code-quality/refactor.md`, which resolves nowhere — the
  file is `code-quality/commands/refactor.md`, and it is cross-pack besides. `/refactor` is a
  global command with per-pack overlays, one of which this pack already ships, so the reference now
  names the command. The same file called `i18n-audit` a *skill* twice when it is a **command**
  here. Both corrected.
- `rules/migration-frontend.md` declared `applies-to: frontend-track, every-code-writing-task-in-frontend`
  while `_topics.md` gates it on `migration_layout_detected` — it claimed every frontend task and
  reached only projects with a V1→V2 layout. Now `severity: must (when a migration layout is
  detected)` + `applies-to: frontend-track, v1-to-v2-ports` — the same shape
  `backend/rules/migration-backend.md` took in the same window, so the two extension rules keep
  matching frontmatter rather than diverging on a field that is otherwise uniform across all 31
  rules in the repo. (The re-grade prescribed a `migration-track` lead; the sibling shape was
  adopted instead, because convergence between the twins beats either wording in isolation and
  every other rule in the repo leads with its own `<pack>-track`.) Frontmatter only; the
  anti-pattern catalogue is unchanged.
- `_essentials.md` asserted "frontend-principles is the single rules file in the pack". `ls rules/`
  returns three. Replaced with the real reason only one is minimal: it is the only unconditional one.

**Every command and skill `## Related` block stopped restating the reader's own filename.**
Five commands shipped a `### Sibling commands in frontend pack` heading under which every line read
`- /<name> — sibling command in frontend pack` — the entry restated the heading, the filename and
nothing else. Below it, `### Skills` and `### Patterns` were bare filename lists, and the *same four*
patterns (`forms`, `i18n`, `rendering-strategy`, `ssr-safety`) hung under every command whether or not
that command reads them. A block that lists a file it never opens is the paper form of the guard
failure above.

Each sibling line now states where the boundary falls rather than that a boundary exists:
`/add-crud-page` **supersedes** `/add-page` for a one-entity list + form + delete bundle (running both
produces two competing shapes for the same entity); it **consumes** the primitives `/add-component`
produces and never authors them; `/add-feature` is the *caller* of both, not an alternative;
`/a11y-audit` and `/i18n-audit` are read-only sweeps whose creation-time subsets are the halts already
in the build commands. Skills are listed with the phase they fire in and what `n/a` looks like. The
pattern lists are cut to what is actually read, and the cuts are named: `rendering-strategy.md` and
`ssr-safety.md` are gone from `/add-component` because a presentational primitive chooses no route
strategy and owns no hydration boundary. Five skills got the same pass on their own `## Related`
(`bundle-analyze`, `image-optimization`, `lcp-audit`, `navigation-speed`, `streaming-ssr`), including
the reciprocals their siblings had already claimed one-way: `skills/lighthouse-ci/SKILL.md`, its related list,
already said "when a JS budget fails here, that skill names the chunk … this one only knows the
total", and `bundle-analyze` said nothing back. It does now. The sixth skill touched, `a11y-scan`,
gained a cross-pack tag in § When to run rather than a `## Related` rewrite.

**Six skills stopped naming other packs' instruments bare.** They cited `bundle-perf`,
`profile-perf`, `web-vitals-field` and `lazy-loading` mid-sentence with no tag; all four ship in the
**performance** pack. Bare, they read as available, and on a frontend-only install the skill simply
has no second half and does not say so. Five now carry the tag *and* an explicit degraded lane — `lcp-audit` labels its element `LCP element: lab-inferred (no
field source)`, `navigation-speed` reports `INP: no field source`, `streaming-ssr` records
`upstream latency: routed out of scope` and `lab only — field impact unmeasured`,
`image-optimization` reports `field confirmation: unavailable`. One rule underneath all of them: a
frontend-only install loses the *confirmation*, never the finding — and the report says which it lost.
The sixth, `a11y-scan`, needed only the tag: its escalation trigger listed `a11y-quick-check`
(ui-ux) beside the in-pack `@accessibility-auditor`, and the in-pack path already covers the lane, so
there is nothing to degrade to.
`streaming-ssr` is the one that changed shape rather than wording: its premise was written as if
`bundle-perf` always raises the "is hydration streaming?" question, so the file now says outright that
when that pack is absent nothing else in the project asks it, which is why the skill carries its own
TTFB trigger instead of waiting to be handed a finding.

**Two unsourced ratios deleted from command surfaces.**

- `/a11y-audit` carried `axe covers ~30%` in its hand-wave list and `Automated coverage ~30%.` inside
  the report footer it *mandates*. The 1.13.0 entry recorded that figure as "gone rather than
  replaced" — true of the `a11y-scan` skill, which is what that bullet was about, and false of the
  command, where the number outlived it in the one line every user of this command reads. Both places
  now state the floor and cite no percentage, and route to `@accessibility-auditor` for the sourced
  treatment: Deque's study reports share of *issues found*, the figure usually quoted beside it means
  share of *success criteria a machine can decide*, and the two are not interchangeable
  (`agents/accessibility-auditor.md:174`). The `_examples/` mirror was corrected in the same change.
- `/add-feature` opened the `**Why.**` paragraph of its Premise with "Every page in a typical
  Vue/React project is ~80% identical scaffolding". No source, and the number was carrying the
  argument for the whole mirror-a-sibling discipline underneath it. Replaced with the
  list of things siblings have actually already settled — routing entry, layout import, fetch call
  site, loading/error/empty states, permission gate, locale-key path — and an instruction to measure
  the delta on *this* repo by diffing two sibling pages, which is a number the command can obtain.

**A guard that reached the command and stopped short of the install it was written for.**
`templates/phases/phase-4.2-apply.md` copies a topic's registered `_examples/` file verbatim when
extraction has no signal for that topic — disproportionately the small, single-pack install a
cross-pack guard exists to protect. So a guard that lands only in `commands/` reaches the source and
never the case it was written for. Three registered fallbacks lagged their sources; nothing in the
gate set catches this, because check 8 of `scripts/validate-pack-consistency.sh` deliberately does not
diff content ("`_examples/<name>.md` is an abridged snapshot … so we do NOT diff content") and only
flags an orphan. It is found by reading.

- **`_examples/refactor.md` deleted.** It was a six-line usage anecdote with no frontmatter, while
  `_topics.md` declared the topic's sections as `[pack_overlay_gates, dispatch, when_not]` and named
  that anecdote the fallback for them. A no-signal install received two bullets — composable
  placement and snapshot churn — in place of the overlay's four gates, including the code-quality
  absent-branch this
  release added at `commands/refactor.md`, in its internals section (`verb source: canonical command (code-quality
  pack absent)`). The fallback is now `commands/refactor.md` itself: the self-fallback strategy this
  same `_topics.md` already uses for `add-feature`, `i18n-rules` and `migration-frontend`. A file that must
  be hand-kept in step with a 24-line overlay is drift surface, not a fallback, and deleting it makes
  this lag structurally impossible rather than merely fixed once. Its two non-duplicative lines were
  merged into the overlay first — the snapshot-churn rule into § Frontend-specific gates → Render
  parity (a snapshot diff is acceptable only when the extraction is provably behaviour-neutral;
  re-recording snapshots to go green is how render regressions ship), and composable *placement* into
  → State.
- **`_examples/add-component.md`** never carried the INP gate at all, so a no-signal install got a
  component command with no per-interaction budget and no `inp: graded inline (performance pack
  absent)` lane to report. This lag is older than this release — the branch landed in the command in
  the correctness pass, not here — but it is the same defect and is closed now, in Phase 6 and
  § Failure modes.
- **`_examples/i18n-audit.md`** never named `.claude/rules/i18n.md`, the file this same release
  finally registered as a topic and the file `@i18n-auditor`'s ui-ux-absent branch degrades *to*.
  Without it the fallback's three passes find drift and grade it against nothing. Added to Phase 3
  Retrieve and to Phase 6 Validate (dynamic-key translation field type; no two-branch locale ternary).

What did **not** cross: the `## Related` rewrites above. The command-side `_examples/` files are
abridged by design and carry no `## Related` section at all, so copying one in would be a structural
change to the fallback shape rather than a repair. Only content with an absent-branch or a rule
pointer was propagated — the two things whose loss is silent.

**Deliberately NOT done, with the reason.**

- **`_authoring-standard.md` §0.6 (no baked-in shop shape) is unenforced, and the pack's own agents
  are the evidence.** Measured here with
  `grep -ciE '/products|/orders|/checkout|checkout|productsService|useProducts|ProductCard'`:
  `api-contract-sentry` 30, `data-flow-auditor` 20, `ui-architect` 6 (a `views/products/` file tree),
  `ui-reviewer` 2 (a `/api/products` code example), `technical-seo` 2, `accessibility-auditor` 2
  (`checkout` used as a generic critical-path noun, which §0.6 arguably permits), `i18n-auditor` 0.
  So six of seven carry some shop shape and two carry a whole narrative. Fixing the one file the
  re-grade named would move the count from six-of-seven to six-of-seven, which is why nothing was
  fixed here: it is one pack-wide decision — enforce §0.6 across all seven with a shared placeholder
  vocabulary, or narrow §0.6 to say what it means (grep patterns may carry concrete paths; route
  matrices and output examples must not). Routed as such rather than started.
- `references/nuxt.md:77` and `references/react.md:94` still carry pack-root-relative cross-pack
  paths (`performance/skills/web-vitals-field/SKILL.md`). Lower severity than the `../../` form §0.7
  names — they at least disclose the pack — but they dangle on a frontend-only install. Left for the
  pass that owns `references/`; the correct form is already shown at `ai-patterns/code-splitting.md`.
- **Command frontmatter `description:` lines: 0 of 7 changed.** The description is a routing surface,
  not documentation — `scripts/apply-adapter-sync.sh` carries it into the adapters' native
  command/skill frontmatter, so re-cutting the seven is an adapter-wide change belonging to a pass
  that re-runs `scripts/test-adapter-fixtures.sh`. Out of scope for a `## Related` repair, and not
  started.

## 1.14.0 — 2026-08-21

Additive, and small enough to state by count so it can be checked against the diff: `agents/` 1/7,
`ai-patterns/` 1/10, `references/` **6/6**, `_examples/` 2/38, plus `_authoring-standard.md`. Nothing under
`skills/`, `commands/` or `rules/` was touched. **`_topics.md` and `_essentials.md` are unchanged, deliberately**
— no artifact was created this release, so there was nothing to register; the one place a new registration was
argued for is under "Deliberately NOT done" with the reason. Two topics, each starting from something the pack
could not previously say.

**What the automated scan cannot decide, said out loud.** `@accessibility-auditor` carried a WCAG 2.2 AA banner
beside an `a11y-scan` skill, and neither file told the reader how little of 2.2 a scan can reach. axe-core ships
exactly one WCAG 2.2 rule — `target-size` (2.5.8) — and Deque's own position is that it "is likely the only rule
for WCAG 2.2 that will be added to axe-core", "because of how few new success criteria in WCAG 2.2 can be
automated without false positives"
([Deque](https://www.deque.com/blog/axe-core-4-5-first-wcag-2-2-support-and-more/)). There is no `wcag2411` /
`wcag257` / `wcag326` / `wcag337` / `wcag338` tag for a run to match on, so **a green `a11y-scan` is not evidence
on five of the six A/AA additions**. The agent now states that, requires each of those lanes to be graded by hand
or marked `n-a` with the reason it is out of scope, and its coverage table gained a target-size / dragging lane
and marks 2.4.11 as manual. Writing `pass` on a lane because the scan was green is the fabrication its own
Premise forbids — the coverage table records what was checked, not what axe skipped.

**Each 2.2 criterion gained its "does not apply" clause**, cited to the matching W3C Understanding page, because
the four false positives they prevent are the ones a WCAG-2.2 checklist reliably produces. 3.2.6 never requires
help to *exist* ("It is not the intent of this success criterion to require authors to provide help or access to
help") — a product with no contact link anywhere is not a finding. 3.3.7 is scoped to one sitting: it "is not
applicable when a user returns after closing a session or navigating away", so a resume-tomorrow wizard is a UX
call while step 4 re-asking what step 1 captured is a conformance failure — and "available for the user to
select" conforms as fully as auto-population, so a "same as billing" checkbox is a complete fix. 3.3.8 *excepts*
object recognition and personal content at AA, so a "select all the buses" CAPTCHA passes it and must not be
filed as a BLOCKER (it fails 3.3.9, which is AAA). 2.4.11 excepts occlusion the user themselves caused, and its
object is the **component**, not the focus ring — a weak-but-present indicator is 2.4.13 Focus Appearance (AAA),
not this. `ai-patterns/forms.md` gained the matching authoring-side entries: the split `maxlength="1"` OTP
control named as an SC 3.3.8 failure unless pasting into the first box distributes across the rest (one
`<input autocomplete="one-time-code">` passes for free), and the 3.3.7 sitting boundary. Both `_examples/`
mirrors (`accessibility-auditor`, `forms`) were updated in the same change so the fallback does not ship the
older advice.

**A miscount in the 1.13.0 entry, corrected in place.** That entry read "the four A/AA additions" and then
enumerated five of them. WCAG 2.2 adds nine success criteria and drops 4.1.1 Parsing as obsolete; **six are A or
AA** — 2.4.11, 2.5.7, 2.5.8 (AA), 3.2.6, 3.3.7 (A), 3.3.8 (AA) — and 2.4.12, 2.4.13, 3.3.9 are AAA
([W3C, What's New in WCAG 2.2](https://www.w3.org/WAI/standards-guidelines/wcag/new-in-22/)). The grading was
never wrong: the 1.13.0 agent already checked all six and its coverage table already had a 3.3.8 row. Only the
sentence was, so it now says "six" with 3.3.8 added to the list. Recorded rather than silently patched, because
a changelog edited without a note is the same class of drift as the sentence it fixes.

**References route to the project's own docs instead of restating them.** All six framework references gained a
docs-routing section, and `_authoring-standard.md` §0 gained invariant **8** as the pack-wide statement of the
rule: a `references/<framework>.md` is the *house opinion* (anti-patterns, ownership boundaries, which lever to
pull), not a hand-maintained mirror of an API surface that moves without it. 1.13.0 is the proof — that release
caught this pack's own `nextjs.md` emitting an API Next had removed. Next.js is the one framework that ships its
docs **inside the installed package**, so `references/nextjs.md` now carries a precedence ladder that stops at
the first rung to resolve: `node_modules/next/dist/docs/` (version-matched, no network) → hosted per-page
Markdown → this file. The version boundary was checked against the published packages rather than assumed —
`next@16.2.0` serves `dist/docs/index.md` as `text/markdown`, `next@16.1.0` 404s — and the file states what to do
on either side of it, including the codemod that fetches a matching copy for older majors and the marker-fenced
`AGENTS.md` block Next 16.3 generates. The other five ship no docs in the package, so each routes to that
framework's hosted machine-readable docs — and each states its **own** shape, because the shapes do not converge:
Vue appends `.md` per page, Nuxt uses a `/raw/` **prefix** with major-segmented paths (appending `.md` returns a
404 JSON body), Svelte publishes tiered whole-doc files and no per-page Markdown at all, React's `.md` is raw MDX
served as `text/plain` and it has no `llms-full.txt`, and Angular's appended `.md` returns **HTTP 200 with
`text/html`** — an SPA shell, which is the dangerous one, because a status-code check reports success while
handing back an empty page. The ladder degrades and never halts: no `node_modules` → hosted, no network → the
reference file, which is exactly why the house opinion still has to be written down locally.

**`_authoring-standard.md` §2's retrofit-target list was stale on all four of its claims** and is now re-checked
against the files instead of against itself. `data-flow-auditor` and `ui-reviewer` both carry a Premise, a
`Verdict:` line and a coverage table after the 1.13.0 re-cut; `accessibility-auditor`'s banner reads WCAG 2.2 AA.
`api-contract-sentry` is reclassified as a **class exception rather than a gap** — it emits an impact report and
says so in its own `description` and Premise ("never a pass/fail verdict"), so the verdict-line item does not
apply to it, the way generator agents already swap items 5–6. §1.1.3 already required closing a gap note in the
same change that closes the gap; this is that rule applied to the list one section down.

**Deliberately NOT done, and why.**

- **No `_topics.md` entry for docs routing**, though one was proposed. Frontend `references/` are not in
  `_topics.md` at all — `templates/phases/phase-4.2-apply.md:318` copies `references/<name>.md` verbatim for
  detected frameworks and never runs them through AUTHOR, so an entry would need a `kind:` and a `fallback:` that
  no mechanism consumes. The convention ships *inside* each reference, which is the file that actually travels to
  the project. `_essentials.md` is unchanged for the same reason: it declares no `references:` key, `--minimal`
  copies none, and a reference-local convention has nothing for minimal mode to carry.
- **The five reference version banners still have not been audited**, and this run produced evidence that at
  least two have drifted. While verifying which packages bundle docs, the npm registry's `latest` resolved to
  Angular 22.1.3 against a banner reading "Angular 17+ / 18 / 19", and `nuxt` to 4.5.2 against a gotcha line
  still calling Nuxt 4 a preview. React 19.2.8, Vue 3.5.41 and Svelte 5.56.10 sit inside their `N+`-shaped
  banners, so those remain literally true but equally un-audited. Each reference now records the exact version
  its docs claims were checked against; re-baselining the banners is a currency audit, which is what the routing
  invariant exists to make less load-bearing, and is not this run's remit.
- **`nextjs.md` is still titled "(App Router, 14 / 15)"** while its new section necessarily spans 14 → 16.3. The
  two are consistent — the scope note under the title already concedes the 14/15 framing — but the title is a
  re-baselining decision, not an additive one.

## 1.13.0 — 2026-08-21

Correctness wave, scoped by count so it can be checked against the diff: every directory in the pack was
touched — `agents/` 7/7, `skills/` 14/14, `commands/` 6/7, `ai-patterns/` 9/10, `rules/` 2/3, `references/` 1/6
— plus `_topics.md`, `_authoring-standard.md`, `_essentials.md` and 18 of the 38 `_examples/` fallbacks.
`rules/migration-frontend.md` and five of the six framework references were **not** re-audited; they are listed
under "Deliberately NOT done" rather than left implied. Every currency claim below was verified against a
primary source in this run; where a source could not be opened, the text says so instead of asserting.

**Things the pack was stating falsely.**

- `a11y-scan` claimed WCAG 2.2 AA while configured for 2.1: `withTags` is an allowlist and `wcag22aa`
  was absent, so SC 2.5.8 Target Size — the criterion `@accessibility-auditor` grades — could not be
  surfaced. Tags re-baselined, and the rule is explicitly enabled because Deque's rule reference states
  the WCAG 2.2 rules ship *"disabled by default, until WCAG 2.2 is more widely adopted and required"*.
  **Newly documented trap, read from the axe-core-npm source:** `AxeBuilder.options()` assigns
  `this.option = options` — it REPLACES the object — so `.options()` must precede `.withTags()` or the
  tag list is silently discarded and the default rule set runs. The skill now ships them in that order
  with the reason inline, plus a verification instruction (the axe API docs do not document how
  `runOnly` interacts with a disabled-by-default rule, so the enable is defensive, not asserted).
  `results.incomplete` is now read and reported as its own "Review items" block: an unresolved review
  item is not a pass. The unsourced "~30% of issues" figure is gone rather than replaced — published
  coverage numbers measure different things and the skill now says what is actually true.
- `streaming-ssr` §5 told the agent to emit `export const experimental_ppr = true` +
  `experimental: { ppr: 'incremental' }`. The Next.js 16 release notes list **both** in the Removals
  table, superseded by Cache Components (`cacheComponents: true` + `"use cache"`). The section is now
  version-gated for 16+ vs 15, because the skill runs against repos on both majors, and halts if the
  enable line is emitted without reading the installed major.
- `references/nextjs.md` shipped the same removed API the bullet above bans, in the file the pack's own
  convention makes **authoritative** for framework specifics — and `@ui-architect` was pointed straight at it
  ("confirm against `.claude/references/nextjs.md` and the version in `package.json`"). A reference that emits a
  deleted API is worse than no reference, so the PPR entry is now version-gated exactly as `streaming-ssr` §5 is
  (15: `experimental_ppr`; 16+: Cache Components — `cacheComponents: true` + `"use cache"`), same source, same
  build-failure warning. The file's header now states its scope honestly: it is written against 14 / 15, only the
  one 16 delta above has been re-verified, and anything config-level or route-segment must be checked against the
  installed major before it is emitted.
- `code-splitting`'s Adapt table offered `next/dynamic(..., { ssr: false })` with no caveat; the Next
  docs state it "is not supported in Server Components. You will see an error if you try to use it."
  `references/nextjs.md` carried the same uncaveated line and now carries the same caveat — the reference and the
  pattern have to agree or the agent picks whichever it read last.
- **Three `data-fetching` detector greps did not work, verified by running them against the doc's own
  examples.** Detector 1's `useEffect\([^)]*...` cannot cross the `)` in `useEffect(() =>` (exit 1, zero
  output). Detector 4's literal `\n` makes ripgrep abort (`the literal "\n" is not allowed in a regex`,
  exit 2). Detector 3's `rg -A2 | rg -v "signal"` filters *lines*, so it drops the `signal:` context line
  and reports the correctly-aborted fetch as a hit. All three replaced with multiline / PCRE forms that
  were run against BAD and GOOD fixtures before shipping, each carrying the reason it is written that way.
- `forms.md`'s async-validation example spread `register('sku')` and then re-declared `onChange`,
  overwriting the library's own handler (its `UseFormRegisterReturn` type declares `onChange`), so the
  field never registered a change and submitted empty. Fixed to pass the callback through the register
  options, with the failure explained — it is silent, which is what makes it expensive.
- `lcp-audit`'s Premise justified itself by saying `fetchpriority` "appears nowhere in the current packs"
  and that `frontend-principles` has no hero carve-out. Both had become false. Replaced with the standing
  justification: the rule states the MUST, only a scan can tell you whether a route has zero or three
  high-priority elements.
- `visual-check` named two different session paths in one file (`test/visual/.auth/state.json` in prose,
  `tests/.auth/user.json` in the scaffold, the config and the MCP arg). Canonicalised on the one the
  scaffold actually writes, and the Playwright-MCP contract (session path, gitignored artifact dir,
  blocked-render HALT) is now declared **shared**, with its ui-ux consumers listed — changing it is a
  cross-pack change. `verify-with-playwright` cites that contract instead of inventing a second one.

**Aged advice corrected, with sources.** `rendering-strategy` said "bundle size = time-to-interactive";
TTI was removed from the Lighthouse 10 scored set (its 10% weight moved to CLS, now 25%) — measure TBT in
the lab, INP in the field. Its "pick ONE strategy per route" hard rule contradicted the pack's own
stream-the-shell MUST and predates partial prerendering: the rule is now "declare the route's rendering
contract" with static-shell-plus-dynamic-holes and server-components-plus-islands as first-class rows.
Its blanket "no client-side fetching on server-rendered pages" is narrowed to re-fetching on mount what
the server already rendered — revalidation is required, not forbidden. `forms.md` dropped
`aria-required` beside a native `required` (MDN: `aria-required` is for controls built from non-semantic
elements) and stopped claiming "some browsers ignore `required`" — the real reasons are that it is a UX
signal, not a security control, and that it is inert under the `noValidate` the file's own example sets.

**`ssr-safety` rebuilt** from the pack's only C-grade pattern to the 1.10.0 shape: per-framework Adapt
table, seven numbered BAD/GOOD detectors with greps that were run before shipping, and closure verbs.
Three of its own contradictions are resolved: the hard rule now grades the **DOM tree**, not
"byte-for-byte" (unfalsifiable at review time, and it made the sanctioned suppression primitive look like
a violation); `typeof window` is graded **by position** — the bug is branching the returned markup, not
the expression itself, which the file previously recommended in one section and forbade in two others;
and "NEVER plain `fetch()` in a component setup block" is scoped to *client* components, because
`await fetch()` in an async Server Component is the documented Next.js primitive and Server Components do
not re-run on the client. New detectors for mismatch-suppression-as-cover-up and for an external store
read during SSR without a server snapshot (React documents that omitting `getServerSnapshot` makes server
rendering throw).

**Cross-pack honesty.** Eight unguarded dispatches into other packs (`api-architect`,
`@design-system-guardian`, `/enhance-ui`, `/design-review`, `design-iterate`, `/align-recheck`,
`/bundle-perf`) now name the owning pack and say what happens when it is absent — the axis is graded
inline and labelled, never silently skipped, and a HALT never redirects into a command the project does
not have. `add-feature`'s existing fallback sentence covered agents only; it now covers agents, commands
and skills. Seven hardcoded `../../<pack>/…` paths that 404 on a frontend-only install are replaced by
bare names + pack tags, which `_authoring-standard §0.7` already required. Nine dead references fixed:
`ai/patterns/components.md` (exists nowhere), the non-existent `a11y.md`/`styling.md` rules,
`@bundle-analyzer` (it is a skill, not an agent), `/ssr-audit` and `/i18n-extract` (neither is a command),
and six skills cited as bare `.md` filenames.

**`add-page` was the only build command that re-inlined the universal pre-flight**, and it dropped five of
the seven reads — including `ai/dynamic/feedback-learned.md`, which is how prior corrections reach a run.
It now links the snippet like its two siblings and keeps only the page-specific reads.

**New: `ai-patterns/auth-session-client.md`** — the largest genuine hole in the pack. The client half of a
login session: the storage trade stated as a trade (XSS blast radius vs CSRF surface vs SSR readability,
not a verdict), single-flight refresh and the 401 stampede that reads as "random logouts" under rotating
refresh tokens, logout as a seven-step fan-out rather than a token delete, cross-tab sync, route-guard vs
render-guard with the three-state `unknown` model, and WCAG 2.2 SC 3.3.8 (paste must work, password
managers must not be blocked). Ownership is stated in the second paragraph: token issuance, rotation and
revocation are the backend pack's, and the *test harness's* session is `visual-check`'s — a different
thing wearing the same word. Ships with its `_topics.md` entry, `_examples/` fallback and an explicit
decision to stay out of `--minimal`.

**Registration + contract cleanup.** `refactor`, `component-playground`, `dev-server-start` and
`verify-with-playwright` had no `_topics.md` entry — `component-playground` is shipped by `--minimal`, so
the pack was shipping an unregistered skill AUTHOR mode could neither generate nor fall back to. All four
registered with `_examples/` fallbacks. `component-playground` gained the prior-art halt it was missing
(if `.storybook/` / `.ladle/` / any `*.stories.*` exists, write a story — do not scaffold a second
explorer), an Output block, failure modes and `## Related`. Banned headings removed (`## Limitations`,
`## Rules`, `## When to use`), and `## Related` added to the six scanners that lacked it — including
`seo-audit`, the reverse link `@technical-seo` had been waiting for. `streaming-ssr` gained the
`## Adapt to the codebase` table §1.1.3 requires of a skill that emits fixes.

**Three cheap a11y gaps closed where the failure is authored**, not in a new artifact: `autocomplete` /
SC 1.3.5 and SC 3.3.7 Redundant Entry as detectors in `forms.md`; SPA route-change announcement (focus +
one live region) as `navigation-speed`'s 8th detector, since it is a navigation mechanism with an a11y
consequence; and table semantics (`caption`, `scope`, `aria-sort`) added to `add-crud-page`'s
sibling-shape halt, which generates tables and never asked.

**All seven agents re-cut, plus two of the three rules.** Every agent `description:` was a capability blurb, so
the seven overlapped at the edges and the dispatcher had to guess; each now carries an explicit trigger set plus a named
anti-trigger set pointing at the sibling that owns the case, and every "sibling agents" section became a
*boundary* section that says where one stops. The cross-pack reads are the substantive change: a read of a
`ui-ux` or `performance` pattern is now gated on that pack being co-installed, with a named inline fallback and
a labelled lane in the output (`SKIPPED (ui-ux pack absent)`, `inline (performance pack absent)`,
`UNVERIFIED (backend pack absent)`) — never a silent skip, and never a pattern name printed for a file that was
not opened. Where two agents could file the same finding, one hard link now says which one owns it: a
locale-omitting cache key is `@data-flow-auditor`'s, not a translation gap; a missing `alt` is an a11y BLOCKER
at `@accessibility-auditor` and an image-indexing nit at `@technical-seo`, filed once.

Per agent, the corrections that mattered. `@accessibility-auditor` claimed WCAG 2.2 AA while grading 2.1 — the
banner is only honest if the six A/AA additions are actually graded, so 2.4.11 Focus Not Obscured, 2.5.7
Dragging, 2.5.8 Target Size, 3.2.6 Consistent Help, 3.3.7 Redundant Entry and 3.3.8 Accessible Authentication
are now checks — Redundant Entry
carrying "there is no reliable grep for this" and a manual walk, rather than a grep that would lie; the
folklore that put an `aria-required` beside a native `required` is gone for the same reason it left `forms.md`;
and the grep for `autocomplete` ships with its own limitation written down (line-scoped, so it misses an
`<input>` whose attributes wrap).
`@ui-architect`'s a11y contract said flatly "Touch targets >= 44×44px", **confusing SC 2.5.8 Target Size
(Minimum) — the AA conformance floor, 24×24 — with SC 2.5.5 (Enhanced), which is AAA and is where 44×44 comes
from** (`@accessibility-auditor` already had the two apart; this was the design side out of step with the audit
side). A design that treats the AAA number as the conformance line over-specifies in one place and
under-specifies in another, so the section now names both and requires the design to say which it holds itself
to. `@ui-architect` and `@ui-reviewer` also both stop asserting a Next cache/revalidate API name from memory:
check `references/nextjs.md` and the installed major in `package.json` first, because that surface has moved
across recent majors and a review that gets it wrong files a false BLOCKER.
`@ui-reviewer` gains the client-session lifecycle its new sibling pattern documents (scattered token access, a
logout that clears the token but not the query cache, N concurrent 401s each firing their own refresh) and now
routes token/theme *fixes* to the ui-ux pack instead of applying them. `@technical-seo` states plainly that LLM
crawlers are out of scope — they read the same server HTML, so the SSR check is the whole of what it can
truthfully claim, and robots-level AI-crawler policy is not this agent's.

`rules/frontend-principles.md`: the ~150-LOC split trigger is restated as a smell threshold that says *look*, not
a rule that says *split* — the real test is more than one reason to change; container-vs-presentational is
restated as the server/client boundary where the framework has one (keep the client boundary low in the tree);
and the blanket `any`/`unknown` ban is narrowed, because `strict: true` types every `catch` binding as `unknown`
and the old wording made correct code a violation — `unknown` is now allowed at a parse boundary and must be
narrowed before it reaches a prop or a render. `rules/i18n.md`: the Must-not banning per-element `dir` was
banning the *layout hack* and reading as a ban on per-element direction as such, which made the correct handling
of runtime text look like a violation; it is now scoped to the hack, and a Must plus a checklist row require
`dir="auto"` / `<bdi>` / `dirname` on user- or API-supplied text, because the root `dir` sets the page's base
direction and cannot rescue an Arabic comment inside an English thread ([W3C i18n](https://www.w3.org/International/questions/qa-html-dir)).
`_authoring-standard.md` §1.1.3 named `ssr-audit` as the outstanding "no Adapt table" gap; both it and
`streaming-ssr` have one now, so the parenthetical says so instead of pointing at closed work.

**Deliberately NOT done, and why.**

- `code-splitting`'s barrel-import detector still lists `date-fns` and `rxjs`: the suspicion that modern ESM
  builds tree-shake from the root barrel was not verified in this run, and rewriting a working detector on an
  unverified guess is how detectors rot. Settling it needs a measured bundle diff, not an opinion.
- **`references/angular.md`, `nuxt.md`, `react.md`, `svelte.md` and `vue.md` were not re-audited for currency.**
  `nextjs.md` was, only because a sibling artifact in this same pass proved it was shipping a removed API. The
  other five may carry the same class of staleness and nobody has looked; treat them as unverified until someone
  does, and read the installed major from `package.json` before emitting any version-sensitive API from them.
- **`rules/migration-frontend.md` was not touched.** It is the V1→V2 parity rule wired directly into the
  migration validator (`extract_inventory_primitives`, `check_per_axis_enumeration`), so re-cutting it means
  reading that validator alongside it — a different piece of work from this pass, and one that is wrong to do
  halfway.

## 1.12.2 — 2026-07-12

**Release narrative** — migrated verbatim from the `_version.json` `summary` field:

visual-check auth scaffold hardened so `npx playwright test --project=setup` actually works:
auth.setup.ts now loads .env dependency-free (Node doesn't auto-load it like Vite), and the turn-on
documents the playwright.config `setup` project (a *.setup.ts file doesn't match default testMatch →
"No tests found" without it). Also: MCP screenshots must go to a gitignored dir (.playwright-mcp/ /
test-results/), never repo root — no rm -rf cleanup that trips the destructive-command guard.
visual-check now has a browser-binary PREFLIGHT (step 0): a missing Playwright browser errors with
"Executable doesn't exist" — often misread as a session/MCP failure — so the skill halts with the
one-command fix `npx playwright install chromium` instead. detect-mcp.sh surfaces the same as a
REQUIRED turn-on note when a frontend + playwright MCP is recommended. visual-check now ships the
DEPLOYABLE authenticated-render scaffold + the new-project creds flow, so any auth-gated project
gets it from /setup-project rather than hand-writing it. The design: creds are a secret the machine
can never bake, so the work splits — the machine scaffolds everything (tests/auth.setup.ts
login->storageState, gitignore, .env slot, MCP --storage-state wiring, runbook), the human supplies
ONE secret once (E2E_EMAIL/E2E_PASSWORD in gitignored .env). Until the session exists, an auth-gated
render HALTS with the 3-step turn-on (fix from the prior release) instead of building blind.
Includes the parameterized auth.setup.ts (login route + email/password/submit selectors detected per
project) and works for both token-in-localStorage and cookie auth.

## 1.12.0 — 2026-07-10

- visual-check: new 'Setting this up on a new / auth-gated project' section — the machine/human
  split (machine scaffolds the mechanism; human supplies creds once in gitignored .env), a
  deployable parameterized tests/auth.setup.ts (login->storageState, token-in-localStorage or
  cookie), and the 3-step turn-on (creds in .env -> generate storageState -> point the MCP/harness
  at it) that setup surfaces and the blocked-render HALT enforces.

## 1.11.0 — 2026-07-10

- visual-check: new 'Authenticated rendering' section (detect route guard -> reuse storageState or
  login-once-and-persist -> point the MCP/browser at the session, never --isolated-with-no-session
  for gated routes -> assert a surface-unique marker before screenshotting).
- visual-check: new 'Blocked render = HARD HALT' section + halt condition — a
  login-wall/redirect/marker-absent render is a failure to authenticate, HALTs the caller (RENDER
  BLOCKED), is NOT downgraded to SKIPPED, and the login screenshot is never saved as the surface
  baseline.

## 1.10.0 — 2026-07-09

- ai-patterns +5 (4 -> 9): data-fetching, list-virtualization, error-boundaries, code-splitting,
  realtime-client. Each is a full specialist (Hard-rule Premise + cite-or-halt, per-framework Adapt
  table, BAD/GOOD+grep detectors, closure verbs, bidirectional Related). Closes the client-side
  data/rendering gap surfaced comparing a frontend consumer (15 patterns) vs a backend one (63).
- rules/frontend-principles.md: added backing rules — Must (server-state
  cache/dedup/invalidation-on-mutation + request cancellation; error-boundary resilience + global
  onunhandledrejection net) and Should (lazy pairs with Suspense+error-boundary and never the LCP
  path; realtime lifecycle reconnect/heartbeat/re-auth/teardown/dedup). Virtualization +
  code-splitting Musts already present -> linked to the new patterns. +5 review-checklist items.
- registration: _topics.md + _essentials.md list the new patterns; _examples/ abridged snapshots
  added; siblings (rendering-strategy, forms, ssr-safety, navigation-speed, bundle-analyze,
  lcp-audit, @data-flow-auditor) reverse-linked in the same change.

## 1.9.0 — 2026-07-09

- commands: creation-time enforcement of the SEO/image/font MUSTs (parity with the existing
  lcp-audit/nav gates). add-page.md — Phase 4 generates the metadata primitive
  (title/description/canonical/OG/JSON-LD/hreflang) for public routes + content-image/font guidance;
  Phase 6 dispatches seo-audit/@technical-seo + image-optimization + font-optimization.
  add-feature.md — Phase 6 adds a SEO+asset MUST verification that HALTs on a missing
  metadata/image/font MUST on any new public route (admin routes report seo:n/a). add-component.md —
  Phase 4 + Phase 6 gate image-optimization for image-rendering components.
- skills: brought the four non-conformant skills to the authoring standard. ssr-audit gained the ##
  Adapt to the codebase per-framework boundary table (Next/Nuxt/SvelteKit/Remix/Angular) and a
  BAD/GOOD + grep for the previously pattern-less tenant-from-browser-state detector.
  component-playground rewritten framework-adaptive (Vue/React/Svelte/Angular prop+control mapping,
  project-primitive mirroring, Premise + Halt) — was hard-locked to Vue+PrimeVue+fixed paths. Fixed
  generic-source leaks: a11y-scan + visual-check route matrices use project-mapped placeholders, not
  a baked-in shop shape. Fixed image-optimization next/image AVIF over-claim (WebP default, AVIF
  opt-in).

## 1.8.0 — 2026-07-09

- references: added SEO + Fonts sections to react.md (react-helmet-async / Remix meta;
  Fontsource/Fontaine), vue.md (@unhead/vue useHead/useSeoMeta), svelte.md (svelte:head + prerender;
  Fontsource), angular.md (Title/Meta services + NEW SSR & hydration section:
  provideClientHydration, v19 incremental hydration, SSR-required-for-crawlers). Upgraded nuxt.md
  SEO from useSeoMeta-only to Next-level parity (canonical + hreflang via useHead/@nuxtjs/i18n,
  JSON-LD, @nuxtjs/sitemap + @nuxtjs/robots). Closes the four-of-six references with no SEO section
  and three with no font section.
- agents: retrofit the two legacy agents to the house contract. data-flow-auditor gains The Premise
  (cite-or-halt + hand-wave hard-halt + verdict-matches-body), a Verdict line, and a coverage table,
  and is promoted sonnet to opus (cross-tenant cache-leak + hydration reasoning is judgment-heavy).
  api-contract-sentry gains The Premise (verdict/coverage stay N/A for an impact report).
  ui-reviewer gains the missing coverage table and lists the image/font/seo skills.
- accessibility-auditor: re-baselined WCAG 2.1 AA to 2.2 AA (description, checklist header, and
  Target Size labeled — SC 2.5.8 at 24px AA vs SC 2.5.5 at 44px AAA). Cross-links: technical-seo
  back-links @data-flow-auditor + @api-contract-sentry (was 4 of 6 siblings); ui-architect budgets
  image-optimization / font-optimization / seo-audit.

## 1.7.0 — 2026-07-09

- rules/frontend-principles.md: reconciled with the v1.5.0–v1.6.0 specialists. FIXED P0
  self-contradiction — the blanket `loading="lazy"` Should (which lcp-audit named as the
  anti-pattern it exists to catch) is replaced by a MUST that prioritizes the LCP/hero image
  (fetchpriority/priority, never lazy) and lazy-loads only below the fold. ADDED MUSTs for LCP &
  images (format/srcset/dimensions/CLS), fonts (font-display/self-host/preload/size-adjust
  fallback/woff2/variable), and SEO (unique
  title+description/canonical/OG/JSON-LD/hreflang/SSR-not-CSR/sitemap+robots via the project's own
  metadata primitive). Updated the Hard-rule banner, Review checklist (+3 rows), and Enforcement
  (LCP/image/font/SEO skills + Lighthouse SEO/best-practices categories).
- NEW _authoring-standard.md (meta, not shipped to projects) — codifies the quality bar:
  cross-cutting invariants (cite-or-halt, mirror-the-primitive, negotiated ownership boundaries,
  bidirectional cross-links, currency=WCAG 2.2 AA / CWV=LCP·INP·CLS, generic-source,
  cross-pack-refs-must-resolve); the skill contract by class (scanner/runner/utility); the agent
  reviewer/generator house-contract; the shipped coding-rules index; and a new-artifact conformance
  checklist. Names the current retrofit targets (data-flow-auditor + api-contract-sentry lack
  Premise/Verdict; ui-reviewer lacks coverage table; accessibility-auditor WCAG-2.1→2.2 rebaseline;
  ssr-audit lacks Adapt table).
- Cross-link graph repair: added `@technical-seo` to the ## Related sibling lists of all 6
  pre-existing agents (accessibility-auditor, ui-architect, ui-reviewer, data-flow-auditor,
  api-contract-sentry, i18n-auditor) — the new agent was previously invisible to the pack
  (one-directional link).
- Bug fixes surfaced by the review: navigation-speed.md:46 shipped a U+00AD soft-hyphen inside the
  `eagerness` key of its GOOD Speculation-Rules example (copy-paste → invalid key → prerender
  silently never fires) — stripped to clean ASCII. dev-server-start.md referenced a nonexistent
  `dev-server-stop` sibling skill (reworded to inline PID-kill) and mislabeled the `a11y-scan` skill
  as `a11y-audit` (a command); verify-with-playwright.md had the same a11y-audit→a11y-scan slip. All
  repointed.

## 1.6.0 — 2026-07-09

- NEW skill image-optimization (kind:skill, primary_frontend_framework_detected) — static
  image-delivery scanner. Seven detectors: legacy format with no AVIF/WebP path, missing responsive
  srcset/sizes, missing width/height or aspect-ratio (CLS — the biggest lever), missing below-fold
  loading=lazy (and the inverse: lazy on the hero → lcp-audit), raw <img> where the framework
  component exists, oversized source into a small slot, missing LQIP/blur placeholder. Per-framework
  image-primitive table (next/image, NuxtImg, NgOptimizedImage, astro:assets, enhanced-img,
  <picture>, CDN f_auto). Explicitly cedes LCP priority-hints to lcp-audit.
- NEW skill font-optimization (kind:skill, primary_frontend_framework_detected) — static web-font
  scanner. Eight detectors: missing font-display (FOIT), critical font not preloaded,
  render-blocking remote Google Fonts <link> not self-hosted, no size-adjust/ascent-override
  fallback (swap CLS), full unsubset charset, too many families/weights (→ variable font), legacy
  format before woff2 / missing format(), framework primitive not adopted. Per-framework
  font-primitive table (next/font, @nuxt/fonts, Fontsource/Fontaine). Cross-links lcp-audit for
  text-LCP.
- Registered both in _topics.md (with metadata/primitive extraction) and _essentials.md
  standard-mode skill list; fallbacks _examples/image-optimization.md +
  _examples/font-optimization.md. lcp-audit gains a cross-link to both (LCP image →
  image-optimization for format/dimensions; text LCP → font-optimization).

## 1.5.0 — 2026-07-09

- NEW skill seo-audit (kind:skill, primary_frontend_framework_detected) — static technical-SEO
  scanner. Nine detector families: (1) missing/duplicate/weak title+meta-description, (2)
  missing/wrong canonical, (3) missing Open Graph + Twitter cards, (4) missing/invalid JSON-LD
  structured data with a page-type→@type table
  (Article/Product+Offer/BreadcrumbList/Organization+WebSite/FAQPage), (5) accidental noindex /
  robots Disallow (and missing noindex on private/faceted routes), (6) sitemap.xml + robots.txt
  correctness, (7) i18n hreflang reciprocity + x-default, (8) crawlability of CSR-only content (→
  rendering-strategy handoff), (9) semantic/link signals. Adapts to the project's own metadata
  primitive via a per-framework table; never introduces a second mechanism; never invents JSON-LD
  values.
- NEW agent technical-seo (kind:agent, primary_frontend_framework_detected, model:opus) — persona
  review layered over seo-audit's detectors, adding judgment automated scans can't make
  (schema/page-type fit, canonical intent, index/noindex policy). Severity-graded (BLOCKER:
  accidental site-wide noindex / duplicate titles at scale / CSR-only crawl content; REQUEST:
  missing canonical/OG/JSON-LD/hreflang). Cites file:line; hard-halts on hand-wave grep; hands
  crawlability to rendering-strategy.
- Registered both in _topics.md (technical-seo agent with cite_evidence:strict + metadata-primitive
  extraction; seo-audit skill) and _essentials.md standard-mode skill list. Fallbacks:
  _examples/seo-audit.md + _examples/technical-seo.md.

## 1.4.0 — 2026-06-25

- NEW skill navigation-speed (kind:skill, primary_frontend_framework_detected) — the dedicated fast
  page-to-page navigation specialist: detects missing/disabled link & router prefetch, absent
  Speculation Rules on MPA surfaces, bfcache breakers (unload/beforeunload → pagehide; no-store warn
  per Chrome CCNS 2025), missing route loading-UI, full-reload-instead-of-soft-nav,
  scroll-restoration mishandling, and View Transitions for perceived-instant nav. Per-framework
  prefetch-primitive table.
- NEW skill streaming-ssr (kind:skill, ssr_enabled) — fast-SSR execution specialist (sibling to
  correctness-only ssr-audit): finds routes that block TTFB on the slowest query and proposes
  Suspense / loading.tsx / streamed-promise / renderToPipeableStream boundaries + Next 15 PPR
  candidates, each citing the blocking call file:line + latency + expected TTFB delta.
- NEW skill lcp-audit (kind:skill, primary_frontend_framework_detected) — static LCP-resource
  priority-hint scanner: lazy hero images, missing fetchpriority=high, absent preload/preconnect for
  the LCP image, framework image-primitive priority flag missing. (fetchpriority previously appeared
  nowhere in the pack.)
- ssr-audit: NEW '### Client-boundary cost (React Server Components)' scan section — unjustified
  'use client' directives, boundary-leak of server-only modules, push-down candidates.
- lighthouse-ci: default budgets now assert interaction-to-next-paint (warn 200) +
  server-response-time/TTFB (error 600) + bf-cache; dropped the proposed TTI 'interactive' assertion
  (removed from Lighthouse 10 scored set); added lab-can't-field-measure-INP callout (→
  web-vitals-field) and the no-store-is-warn / unload-is-hard bfcache note.
- All six references/<framework>.md (nextjs, nuxt, react, vue, svelte, angular) gained Navigation &
  streaming + Core Web Vitals / Images sections teaching the framework's actual prefetch + streaming +
  LCP-priority primitives.
- frontend-principles: added Must — Navigation speed (prefetch primary links / Speculation Rules),
  Must — Streaming (stream the shell), Must — Instant loading state (layout-stable skeleton), and
  Must-not — bfcache safety.
- rendering-strategy: added a ranked 'TTFB levers' block (parallelize → edge → SWR → 103 Early
  Hints) + a navigation-speed cross-link.
- Creation commands now ENFORCE the new fast-render/nav MUSTs (not just reference them): add-page +
  add-crud-page wire prefetch / instant-loading / streaming / LCP-priority into Phase-4 generate +
  their Sibling-shape mechanical halt (counts toward gap_count_in==gap_count_closed) + a Phase-6
  navigation-speed dispatch; add-crud-page adds list→detail row-prefetch + list/form skeletons +
  virtualization for the hot list↔detail path; add-feature's Phase-6 perf-budget gate now HALTs on a
  missing navigation-speed / streaming / instant-loading MUST on any new route (regardless of spec)
  and routes field INP to web-vitals-field; add-component gates LCP-priority + INP-budget parity for
  hero / heavy-handler components. New '### Skills' Related subsections list the specialists.
- Review-time enforcement (symmetry with create-time): ui-reviewer gained Navigation-speed +
  Core-Web-Vitals (LCP/INP) checklist sections + streaming + RSC client-boundary checks in SSR
  review, reads inp-responsiveness, and lists the four specialist skills for deep audit;
  ui-architect now decides the streaming boundary in §1 Rendering strategy and budgets
  INP/TTFB/navigation + LCP-element priority in §7 + instant layout-stable loading in §8;
  data-flow-auditor cross-links streaming-ssr on SSR render-time waterfalls. Closes the agent gap
  the original review didn't scope.

## 1.3.0 — 2026-06-22

- Sync-chain repair: _topics.md now declares migration-frontend as a rule (kind:rule, gated by
  migration_layout_detected so it only ships when the migration pack is loaded — mirrors
  backend/migration-backend). rules/migration-frontend.md shipped in the pack but was absent from
  the topic list, so /setup-project AUTHOR-mode generation never surfaced it. Fallback points at the
  canonical authored shape (rules/migration-frontend.md).

## 1.2.0 — 2026-06-16

- add-feature: NEW prior-art gate (Phase 1, all tiers) — distinct from the intent gate (which routes
  the request); searches by behavior for an already-shipped page/flow/component and HALTs to the
  user on a near-duplicate.
- add-feature: NEW new-dependency gate (Phase 4, all tiers) — an npm package no sibling imports
  halts for a dependency review (maintenance / license / bundle-size / supply-chain) before it
  lands; replaces the weaker Phase 7 'ADR proposed' afterthought. Added matching invariant.
- add-feature: standard-tier closure-verb row now requires a bundle-size delta check on any new
  shared wrapper / lazy-route / heavy import (was Phase 6, ungated by tier).

## 1.1.1 — 2026-06-13

- add-feature: wired the universal --plan handoff flag (templates/snippets/plan-flag.md).
- add-feature: sibling-shape halt now maps its per-gap closed/still-open/regressed tracking onto the
  shared per-file verdict vocabulary (aligned/drifted/no-siblings) in
  templates/snippets/sibling-shape-halt.md.

## 1.1.0 — 2026-06-10

- add-feature Phase 6: NEW observability sign-off — error tracking covers new routes/components,
  route-level perf signal + analytics events mirror siblings, no console.* as the only failure
  signal; projects with no observability layer report 'observability: none configured' explicitly.
- add-feature Phase 6: NEW release note (heavy tier) — feature flag or flagless-with-rationale,
  rollback path, staging/preview verification.
- add-feature Phase 4: missing-agent fallback — uninstalled reviewers are performed inline against
  their pack/domain checklist, never silently skipped.
- add-feature: 'Phases applied' now tier-scoped (heavy = all 7; trivial/standard run their
  ceremony's subset) — matches the closure-verb table instead of contradicting it.
- _topics.md: add-feature topic entry added (was missing — AUTHOR-mode generation never produced the
  command despite it shipping in the pack).

## 1.0.0 — 2026-04-26

- Initial baseline.
