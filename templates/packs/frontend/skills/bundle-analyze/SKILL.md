---
name: bundle-analyze
description: "Use when asked why a web app's JavaScript is big or slow to download, after adding a dependency, or before a release: size per page, what pulls each heavy package in, duplicates, old-browser code, and development or mock code shipped to users."
kind: skill
pack: frontend
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: bundle-analyze

Every finding names the file, its **brotli** bytes on the page that pays, and the import that pulls it in. "The bundle is big" is not a finding. It owns `/bundle-perf` rows B1 (§1-§3), B2 (§4-§5), B4 (§6) and B5 (§7).

## Run

1. `bash scripts/bundle-analyze.sh <repo-root>` from this skill's folder: source and lock-file half always, build half when a production build exists. No shell: read `package.json`, the bundler config and every entry file, and answer §4, §6 and §7 from source.
2. Build for production with the lane's command. A development server lies about size.

| Lane | Build | Bytes per page | Who pulls it in |
|---|---|---|---|
| Vite, SvelteKit | `npx --no vite build --manifest` | manifest walk (`proof-oracles.md` § "Bytes per route") | `rollup-plugin-visualizer` with `brotliSize` |
| Next | `next build` | `npx --no next experimental-analyze --output` | the same |
| webpack, Rspack | `npx --no webpack --json` | `size-limit` | `webpack-bundle-analyzer`, `@rsdoctor/cli` |
| Nuxt | `npx --no nuxi analyze` | `size-limit` | the same, compressed column |
| Angular | `npx --no ng build --stats-json` | `size-limit` | the stats file |

Label each number `measured (brotli, <tool@version>, <sha>)`.

## Classes

### 1. Bytes per page
The entry (every page pays) and what each lazy page adds. Two builds of one commit agree exactly. Critical: the entry grows by over 50 KB in one change; high: twice the budget; medium: over it.

### 2. Largest files
The five largest in the entry and the five largest lazy ones, with the pages that load them. A lazy page file is not first-load cost.

### 3. Heavy packages and the import that brings them
For each package over 10 KB in the entry: find `from 'pkg'` and say whether it sits in a shared layout or one page, and whether a smaller path exists. Where to split: `code-splitting` pattern.

### 4. Duplicates
Group 4a, then `pnpm dedupe --check`, `npm dedupe --dry-run` or `yarn dedupe --check`. A fault when both copies are in the **client** build; name both users and their ranges. Two copies of the UI framework: high (hooks break). Over 10 KB: medium. Else low.

### 5. Unused files, exports, packages
`npx --no knip --reporter compact`. Check a re-export by hand. Low.

### 6. Old-browser code for new browsers
Words: `target: 'es2020'`, `safari14`, `ie 11`, `core-js`, `polyfill.io` (also a security row: it was taken over in 2024). Safe: a measured share of old browsers, files new browsers skip (`plugin-legacy`), a `tsconfig` that only checks types. Medium.

### 7. Development code in what users download
Words: `msw`, `setupWorker`, `@faker-js`, `why-did-you-render`, `react-scan`, `redux-logger`, `devtools`, `seed`, `fixtures`, `MOCK`, `DEMO`.
**Read the import, not the `if`.** For each such package or mock file, find who imports it and follow that to a page or entry:
- `import … from` at the top of a shipped file: it is in the bundle, whatever condition stands around its use, and also when the condition is false in production. Source proves it: report the import line.
- `await import(…)` inside `if (import.meta.env.DEV)` or `if (process.env.NODE_ENV !== 'production')`: dropped. Safe.
- `await import(…)` behind any other flag: the file is still built and can still be asked for. Report it lower.
- A mock branch chosen by a flag while running: both sides ship.

Safe: a package that ships an empty production version (`@tanstack/react-query-devtools` by its default export), a worker file only copied to `public/`. With a build, group 7b shows the marker in the output and settles it either way. A served `.map` is a
row here and an exposure for `xss-scan` (security). Medium; high when mock data can answer a real user.

## Where the budget comes from

The project's own number wins, in its own unit (gzip and brotli never compare): `ai/runtime/perf-budgets.md`, `size-limit`, `lighthouserc.json` (that one sums the whole page). None: compare with `THR-WEB-BUNDLE` (150 KB brotli, first load), say it is a
default, and report "no budget declared"; never `OVER BUDGET`. A failed budget names its file or package.

## Proof and report

Bytes before and after (V150), the marker absent from the output (V151). Lighthouse 12: `duplicated-javascript`, `legacy-javascript`; 13: the `-insight` names. What looks wrong and is not: `precedents/performance.md` § 64, § 83-90.

One line per finding, opening with the `path:line` of the import or setting. No build: `Unconfirmed` with the build command, except where source proves it (§6 target, §7 first case). Close with all seven classes: `checked (…)`, `N/A (<why>)` or `NOT-RUN (<why>)`.

Neighbours: `critical-path-scan` (third-party tags), `lighthouse-ci` (its JS budget needs a name from here), `lcp-audit`. Without `/bundle-perf` (performance pack) this is the only size check: say so.
