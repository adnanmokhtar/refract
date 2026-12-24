---
name: naming-layout-scan
description: "Use when asked whether files, folders and identifiers follow the naming and placement rules a project declares: wrong case, a prop or hook without its prefix, a word the glossary retires, a test or barrel in the wrong place."
kind: skill
pack: align
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: naming-layout-scan

A name is how the next person finds the code. It is wrong only against a rule the **project declares** for that place, and never when a framework or a contract fixes it.

## Run it

`RUN=<folder outside the repo> bash <this folder>/scripts/naming-layout-scan.sh <root> [code-root …]`

It reads (or builds) `$RUN/oracle` and checks every path and identifier with `name-check.py`. Read the first lines: one per rule, `matched N files · k candidates in f files · e exempt`. `NOT RUN (vacuous…)` means the rule matched nothing and proves nothing. `-> AL-04 candidate` means most files break the rule: the doc may be stale, so those rows are advice, never renames. The lines of group **2c** (booleans, handlers) are there to read, never rows without a declared rule. Per-stack tools: `references/lanes.md`.

A small tree: list every file and folder, and ask each rule of each one, then of each exported name and prop.

No shell: take each naming line in `ai/conventions.md`, `.ls-lint.yml` and the lint config, and list the files in its scope.

## When it is a finding

All four:
1. **A rule covers this place**: a lint rule at `error`, or a line a person wrote. A generated line gives one question per rule. A contested habit is AL-02 in `convention-oracle`. Most siblings doing it is not a rule.
2. **No framework fixes the name**: `page.tsx`, `[id].tsx`, `$param.tsx`, `+page.svelte`, `App.vue`, `index.*`, `__init__.py`, `conftest.py`, `_test.go`, dated migrations, role files a CLI writes.
3. **No contract fixes it**: a JSON field (`@Expose`, `@JsonProperty`, `alias=`), a column (`db_column`, `@Column({ name })`), an env var, a public URL, a third party's word, generated code. That rename is `/refactor` with an ADR.
4. **The rename can be proved** (V402): references resolve, types and build pass, no serialised name moves.

## The classes

LOW unless said otherwise. Naming is never High.

### 1. File or folder name (AL-16)
Which rule is the **nearest** one? A deeper ls-lint key replaces its parents. Does the file name match what it exports, when the rule says so? Check folders as well as files, and every app in a monorepo. Does anything reach the path by a string (a dynamic import, a route list)? A case-only rename needs two `git mv` steps.

### 2. Identifier (AL-17)
For each declared pattern (a boolean prefix, a hook prefix, a class or function case): which props, functions, types and constants break it? MEDIUM when exported. Rename with the language server, never by text.

```
BAD:   type PanelProps = { open: boolean }          eslint.config.mjs:44 naming-convention, booleans start with is/has/should
GOOD:  type PanelProps = { isOpen: boolean }
```

### 3. A word the glossary retires (AL-18)
For each "avoid" word: does it appear in an identifier, a file name, a route string, an event name or an i18n **key**? Not in copy or catalog values. When it is on a wire (a public URL, an event others consume, a column), report the internal places only and route the rest to `/refactor`. A protocol's word (`client_id` in OAuth) is not drift. No glossary: `N/A`.

### 4. Placement (AL-19)
For each placement rule (tests beside their file, each feature has an `index.ts`, the folders `ai/modules.md` names): which place breaks it? A module the doc lists and the disk lacks may simply not be built yet: say so. Proof V404: the boundary tool is green on every module, and its patterns still match more than 0 files.

## Owners

API field and path casing (AL-24): backend `api-consistency-audit` §3. i18n key namespaces (AL-27): frontend `i18n-scan` §2. Layers and private imports (AL-20, AL-21): code-quality `architectural-diagnosis`. A silenced naming rule: `convention-ratchet-scan` §1. A rule at `warn` or not in CI: `convention-oracle` §3. Pack not installed: `N/A (owner pack <x> not installed)`.

Large results: group by rule, wrong shape and folder, one decision per group; newest files, then exported names; read 30 groups. The rest is `Live, unreviewed (k groups / n hits)`, or `Live, ratcheted (…)`.

## Output

One line per finding, standing alone, opening with its full path. One place broken under several rules is one row naming them all:

```
apps/web/src/panels/sidepanel.tsx  §1 AL-16 LOW  `sidepanel` should be `SidePanel`; oracle ai/conventions.md:12 "Component files are PascalCase" (T2). No dynamic import. V402. Fix: rename.
```

Then all four classes: `checked (k → m)`, `N/A (no rule declared)`, `blocked (reason)` or `Live, …`.

## Stops

- No row without the site, the oracle line or rule id, and the expected and actual shape.
- Never rename a wire, database, env, generated or framework name here.
- A lane that did not run is `blocked` or `NOT RUN`, never zero.
- Refute with `../../../../snippets/refute-before-report.md` § 10 and `../../../../snippets/precedents/align.md`. Alone: a second pass, tagged `self-verified`.
