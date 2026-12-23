---
description: "Install Storybook with the MCP addon and a story for every shared component; on a repo that already has it, write stories only for the components added since."
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /setup-storybook [app-dir]

Two modes, detected and never asked:
- **CREATE:** no `.storybook/`. Install Storybook with `@storybook/addon-mcp`, mount the app's providers, write a story for every shared component.
- **UPDATE:** it exists. Say so, write stories only for components that have none, repair the MCP entry. Never run the installer again.

`app-dir` is the repository root, or the front-end member of a monorepo; ask only when two members draw components. A story is an example an agent will copy, so it keeps the project's own rules. Not for one throwaway look (`component-playground`), a new component (`/add-component` writes its story) or picture baselines (`visual-check`).

## Phase 1: Understand
- Framework and builder from `package.json` give the Storybook package (`@storybook/react-vite`, `vue3-vite`, `sveltekit`, `nextjs-vite`, `angular`).
- **Release age:** read `.npmrc`, `pnpm-workspace.yaml`, `.yarnrc.yml` for a minimum release age. Take the newest version older than it (`npm view storybook time --json`) and pin every `@storybook/*` to that exact version. Never add an exception or a flag to pass it.

### Prior art (mandatory)
```bash
ls -d <app-dir>/.storybook <app-dir>/.ladle <app-dir>/histoire.config.* 2>/dev/null
rg --files -g '*.stories.{ts,tsx,js,jsx,mjs,svelte,mdx}' -g '*.story.{vue,svelte}' -g '!**/node_modules/**' <app-dir> | head -5
```
Look too for a gallery page in the app, or a test that wants a page per component. Another explorer or a gallery: **stop and ask** move it, keep both, or stop ([`ask-policy.md`](../../../snippets/ask-policy.md)).

## Phase 2: Inventory
A component counts when it is a `.tsx`, `.jsx`, `.vue`, `.svelte` or `*.component.ts` file in the shared folder that exports drawn markup. Not pages, hooks, providers, layouts, tests. Most imported first. It is covered when a story sits beside it or names it as `component:`. A story whose component is gone is listed, never deleted.
**Print the list and let the user strike or add** before writing (CREATE, or a gap over about 12).

Read [`phase-3-always-reads.md`](../../../snippets/phase-3-always-reads.md), the app's entry and providers, text and direction setup, theme, fonts, the lint and test configs, and the tests that walk the source: they will scan the stories. Props come from the component's source only; a gallery and real call sites give the examples.

## Phase 3: Install (CREATE)
```bash
cd <app-dir> && npx storybook@<version> init --yes --no-dev --package-manager <pm>
```
Then read the diff and cut it back:

| `init` did | Do |
|---|---|
| rewrote the lint config | restore it; add `...storybook.configs['flat/recommended']` by hand, the plugin in the package that owns the config |
| put a browser project in `vitest.config.*` | keep both in that file, name the old one `unit`, point `test` and `test:watch` at `--project unit` |
| added `@chromatic-com/storybook` at `"latest"`, `@vitest/coverage-v8` | remove both unless asked for |
| wrote `src/stories/` | delete it |
| `getAbsolutePath()` | plain names, except with Yarn PnP |

Keep `addon-docs`, `addon-a11y`, `addon-vitest` (the MCP needs it), `addon-mcp`.
- `main`: only the source globs; `staticDirs: ['../public']`, or fonts are lost; the app's own Vite config is reused.
- `preview`: the app's stylesheet; one decorator with the providers that need no server (theme, a fresh query client with `retry: false`, direction, router, hosts); toolbar switches for language and theme, their hooks inside a component; `a11y.test: 'todo'`, raised to `'error'` per clean component.
- Tests: `test.projects` in the **default** `vitest.config.*`, one named `unit`, one `storybook` with Chromium. In another file the panel and `test-run` find no project.

### Stories
More than about 12: batches of about 11, one helper each, separate files; each runs format, lint and its own stories. Typecheck and the full suites run once, at the end.

Beside the component, `button.stories.tsx`:
- `component`, `title: '<Category>/<Name>'`, `tags: ['autodocs']`, one sentence of purpose; `args` and `argTypes` from the real props; callbacks through `fn()`.
- `Playground`, then one named story per state that looks different (variants, sizes, disabled, pending, empty, error, long text), each with one line saying when to use it. An overlay is open in one story. Data comes through props, no network.
- Text in the product's main language, from its own files.
- **The import tag (mandatory).** Without it the MCP prints an import that does not resolve. In a JSDoc block on the component: `@import import { Button } from '@/shared/ui/button';`, with the path the app uses most (count it). Never change code.

A project's own source tests scan stories. Fix the story, not the test: a helper name used once, no copied function body, `aria-label` written on the tag, a required prop passed by hand, the app's text and digit rules. One exception: a test that wants a doc per module skips `.stories.` as it skips `.test.`.

## Phase 4: Wire
- Scripts `storybook`, `build-storybook`, `test:stories`; `.gitignore`: `storybook-static`, `*storybook.log`.
- `.mcp.json`: `~/.claude/scripts/detect-mcp.sh <repo> --apply`.
- One line in `ai/dynamic/changelog.md`.

## Phase 5: Validate, in this order
1. Typecheck (build workspace packages first). 2. Lint. 3. The **full** unit suite, compared with the base branch. 4. `test:stories`; a first run that fails with `Failed to fetch dynamically imported module` is run once more, a second time is real.
5. The MCP, with the server running: `initialize`, `tools/list`, `docs-list` (count = components with stories), `docs-show` (the app's import path), `test-run` on two stories. POST JSON-RPC, `Accept: application/json, text/event-stream`, keep `mcp-session-id`.

**Stop if:** a story passes a prop the source lacks, or imports what its layer may not; a component has no story and no reason; `docs-show` prints the package name; the unit suite has a new failure; a `@storybook/*` version is not pinned or differs.

## Output format
Mode, version, prior art, inventory (written, skipped with file, line and reason), what was cut back, tests, MCP. `Status: COMPLETE | BLOCKED on <halt>`.
`## What to do next`: MUST FIX, SHOULD FIX, OPTIONAL, each with file and line, fix and check; start Storybook before an agent session; run this again after adding components.
