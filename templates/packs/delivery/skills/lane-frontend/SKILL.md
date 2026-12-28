---
name: lane-frontend
description: Frontend build lane of a delivery run. Read by @architect, @implementer and /add-feature for how a page or component is designed, built and checked; not run on its own.
kind: skill
pack: delivery
allowed-tools: Read, Grep, Glob, Edit, Write, Bash
---

# lane-frontend: how a page or component is built

`/add-feature` owns the size, the plan, the contract and the verdict. This page owns how a frontend builds. Read only your part: the first gates, § Phase 1; design, § Phase 2; code, § Phase 3 to 4; checks, § Phase 6. Names below (`BaseModal`, `useCrud`) are examples: use the project's own.

**The sibling page settles the shape:** wrappers, data hook, service layer, permission gate, lifecycle hook, language keys. Copy it and add only what is new. It never settles a guarantee: a sibling with no empty state, a raw `fetch` or a hard-coded colour is a defect to report and fix, not to copy.

Ask a person ([`ask-policy.md`](../../../../snippets/ask-policy.md)) only when no sibling page exists, a new shared wrapper is needed, or the framework itself would change (state library, router, server rendering). A new moving part is a decision card ([`decide-before-change.md`](../../../../snippets/decide-before-change.md) § 1, § 8). Anything else: decide, write one line.

## Phase 1: Understand

### Intent gate

Is it new? "Enhance, polish, redesign" → `/enhance-ui`, else `/polish`. "Align, drift, clean up" → `/align-recheck` when installed, else `/align`. "Broken, wrong, crash" → `/fix-bug`. "Audit, review" → `/frontend-audit` or `/design-review`. "Try variants" → `design-iterate`. Say so and stop, unless told to go on. Unclear: ask one question, new function or better look?

### Prior-art gate

Does the page, flow or component exist under another name? Search routes, pages, hooks and services by what they do. Found: extend it and name it in the plan. Replacing it, or a second one, needs a written reason.

### Data-sensitivity gate

Does it touch a credential, payment card, government or tax number, health or biometric record, or someone else's access token? Then:

1. It is sensitive, however ordinary it looks (`risk-tier.py --run=<id> --write`).
2. The value is taken by the provider's own field and the app keeps a token. An input of ours bound to it is a **HALT**, and a sibling that does it is a defect.
3. It is never a table column, filter, fixture, log line or analytics property.

Write `data-sensitivity: none`, or the class and how it is taken.

### Inputs

What the user sees and does, which roles, where they enter, where each state lives, which endpoints, languages, themes, devices. Read them from the design, the spec and the siblings; ask only what is left, once.

## Phase 2: Design slice

`@architect` writes it into `design.md` (with `ui-architect` when installed): routes, components, state, server calls, language keys, accessibility, tests, open questions. The shape: [`references/design-slice.md`](references/design-slice.md). With the ui-ux pack, `@ux-designer` already wrote the flows and `## State matrix` in `ux.md`: leave the matrix out.

## Phase 3: Retrieve

`CLAUDE.md`, `ai/conventions.md`, the business and persona pages for the feature, the patterns it touches (`forms.md`, `i18n.md`, `rendering-strategy.md`, `ssr-safety.md`), `.claude/rules/`, `references/<framework>.md` of the frontend pack, the sibling folder, and the endpoint's real request and response types.

## Phase 4: Generate

1. The project's components, never hand-rolled ones. One styling system.
2. Every string is a language key, in every language, at the same path.
3. Each state has one home: component for open and closed, store for shared, URL for what can be linked, server for the truth.
4. Server data through the project's own pattern, typed at the boundary.
5. A form is checked by a schema, and again on the server. A server action is a public endpoint: check its input and its caller.
6. Loading, empty, error and success on every screen that waits. Reuse the project's shared component for each.
7. A submit cannot run twice, keeps what was typed when it fails, and says why.
8. A server-side fetch states its cache. Client files never import server-only code.

### New-dependency gate

A package no sibling uses never lands silently: every user pays for it on every load. Check the lockfile first. Then `security-auditor` reviews it: last release, open CVEs, license, size after gzip and tree shaking, and whether the platform or a package you have does it. Not installed: record those facts with their commands, report `UNREVIEWED(dependency)`, INCOMPLETE. Record the choice in the PR, or an ADR for login, payment or crypto.

### Sibling-shape halt

Compare with two siblings. It halts on: a raw dialog, paginator, dropdown or form where a wrapper exists; another lifecycle hook (`onMounted` where siblings use `onActivated` for a kept-alive page); a key missing in one language; not using the project's main hook; a wrapper button left showing because its prop defaults to true (removing the handler does not hide it: set `:show-delete="false"`); a file outside the module's paths. Count the gaps in and the gaps closed: unequal, or a new one, is a HALT. Verdict words: [`sibling-shape-halt.md`](../../../../snippets/sibling-shape-halt.md).

### Standards gate

[`standards-gate.md`](../../../../snippets/standards-gate.md) with `web`, plus `data` for a query, schema or local store. An open row is `INCOMPLETE`.

## Phase 5: Update

One line in `ai/status.md`; `ai/modules.md` for a new module; a pattern file only from three uses; `Spec: <Spec-ID>` everywhere when there is one.

## Phase 6: Validate

- Lint, types, the touched tests, languages complete.
- **In a real browser:** `dev-server-start`, then `verify-with-playwright`: open, act, assert, screenshot, zero console errors, in each language and at phone and desktop width. Skipped only when nothing drawn changed, with the reason.
- **Accessibility:** `a11y-scan` § 1 on each touched state, no new serious violation. A Lighthouse score is not this check. Labels, focus order, visible focus, focus back after a dialog.
- **States (G12):** `python3 .claude/skills/state-matrix/scripts/state-matrix-lint.py --run=ai/runs/<run_id> --base=<merge-base>`; without ui-ux, `UNREVIEWED(states)`.
- **Speed, each new route:** its links prefetch and it paints a stable skeleton at once (`routing-scan` N1, N4), a slow query does not hold the shell (`streaming-ssr`), the main image is hinted (`lcp-audit`). Bundle size with `bundle-analyze`, or `bundle: unmeasured`, never "acceptable". Field INP: `web-vitals-field`.
- **Each new public route:** its own title, description, canonical, share tags and structured data, `hreflang` when translated, drawn on the server (`seo-audit`); images and fonts (`image-optimization`, `font-optimization`). Behind a login: `seo: n/a`.
- **Signals:** errors of the new screen reach the error tracker as the siblings' do, and its analytics too. None in the project: `observability: none configured`.

Readers, sent together (which sizes: `/add-feature`): `@ui-reviewer`; `@ux-reviewer` on any drawn change, else `@accessibility-auditor`; `@i18n-auditor` with languages; `@design-system-guardian` with a design system or several themes; `/security-audit --working-tree` once, for HTML or a link built from data, a credential, a permission-gated control, or a new endpoint call. Not installed: `UNREVIEWED(<axis>): <name> not installed (<pack> pack)`, INCOMPLETE. Never grade it yourself.

Built from a spec, or it needs a release note: [`lane-spec-full.md`](../../../../snippets/lane-spec-full.md).

## Phase 7: Improve

`/learn-from-task`; a stale convention or drift goes to `ai/dynamic/drift-log.md`.

## Hard rules

- No placeholder and no hard-coded text in what ships.
- Every control works from the keyboard and shows its focus.
- No drawn change ships unseen: a browser run, or a checklist with screenshots.
- What a task hands to `/add-page`, `/add-component` or `/add-crud-page` follows `lane-backend` § Dispatch contract. Old drift is `/unify-surfaces`, not this lane.
