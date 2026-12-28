---
name: extract-codebase-overview
description: "Reads a whole codebase once (stack, modules, base classes, data, API, conventions, tests) into .claude/_extracted-codebase.md, the file every later setup step reads, each claim cited. For /setup-project Phase 2 and /refresh-knowledge."
kind: skill
pack: learning
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# Skill: extract-codebase-overview

Writes `.claude/_extracted-codebase.md`: one file so complete that nobody after it has to search the code again. Skipped when there is no code yet.

- **Every claim shows where it comes from** (`phase-2-profile.md § Provenance discipline`): a citation `<path:line>` that resolves means found; else `[inferred: <basis>]` or `[unconfirmed]`.
- **A sample says it is one.** A section read in part carries `[SAMPLED: <seen>/<present> <unit>]` on its heading. A citation proves its own file, never the rest: "all entities carry a tenant column" from a sample is `[inferred: <basis>; sampled <seen>/<present> <unit>]`.
- "None found" is a good answer: `<NOT-DETECTED: <section>: <reason>>`. No `etc.`, no "roughly", no row without a path. Nothing solid after a second look: `[EXTRACTION-WEAK: <section>]`, and the later phase copies the generic file for that topic.

## Inputs

`project_root`; `output_path` (default `.claude/_extracted-codebase.md`); `parallelism` (default 6). From Phase 1, all required: `repo_shape` (`single`, `monorepo`, `workspace`), `shape_signal` (the rule that decided it), and `members`, a list of `name`, `root`, `manifest` (`(none)` is allowed; `single` has one member with root `.`).

## Procedure

**With two or more members, every step runs once per member and every row names its member.** One verdict over all of them is wrong for each.

### Step 1: Stack
From the manifests and lockfile. → `## Stack`

### Step 2: Repository shape
Take `repo_shape`, `shape_signal` and `members` as given; do not work them out again. No `members`: write `[SHAPE-INPUT-MISSING: members not handed in by Phase 1]` and stop. One entry per member, same order, none added, none dropped, with its manifest type and a one-line purpose. → `## Repository shape`

### Step 2.5: Count the source files, before any prose
From `git ls-files` at `git rev-parse --short HEAD` (`census_method: git-ls-files`). Take out tests, manifests, lockfiles, generated and vendored files, other extensions, and **name each thing taken out**. One count per member, plus `(root/other)`. No git: `find` with a written exclude list, `census_method: find`. Record `walk_scope` (folders entered, depth or ranking, parallelism). The limit and the population of each section are in `references/coverage.md`. → `## Coverage`, written last, placed **first** in the file.

### Step 3: Architecture
Per member. Check the direction of imports on 5 to 10 files a layer, and name what breaks it. → `## Architecture`

### Step 4: Modules
Every folder in the member's own source tree that holds a unit of behaviour. One row: member, name, path from the repo root, layer, purpose, main entity, file count. At most 80, then `(+N more)`. → `## Modules`

### Step 5: Base classes
Count dependents over tracked files only, never vendored code. Three or more: invoke `extract-base-class-idiom`, into `.claude/_extracted-idioms.md`. Fewer: name, path, count. → `## Base classes`

### Step 6: Data model
Each entity: name, path, table, columns with types, relations, soft delete, tenant column. At most 60, then `(+N more)`. → `## Data model`

### Step 7: API surface
**Every** controller or router: name, path, prefix, number of endpoints, access rule. The response envelope and the error mapper. No limit: read them all. → `## API surface`

### Step 8: Conventions
10 files for each category: file names, class names and suffixes, properties, columns, test names and place, constants, imports and aliases, dependency tokens. **The sample disagrees with itself: record the split, never a winner:** `[CONTESTED: <A> <n>/<sampled>, <B> <m>/<sampled>]`, a citation for each side, the claim marked `[inferred: …; contested <n>/<m>; sampled …]`. If one side is the newer one, say so and still give both. These rows become rules: a rule made from a 6 to 4 split makes the next agent "fix" correct code. → `## Conventions`, with the suffix table

### Step 9: Signals that cut across
Tenancy, access, payment, AI, currency, search, jobs, i18n. One line each, only these three words:
`<signal>: <confirmed|partial|not-detected> [<matched>/<present> files; entry: <path:line>, <path:line>]`
Something said of everything (tenancy, i18n, access) is `confirmed` only when matched equals present; else `partial`, naming what it covers. Something that merely exists (a payment SDK in use) needs two files. A dependency nobody imports is not a signal. → `## Cross-cutting concerns`

### Step 10: Tests
Count, tool, place, e2e, how things are faked, what CI runs on a pull request. → `## Tests`

### Step 11: Anti-patterns seen
Prints, untyped escapes, empty catches, `TODO`, ignore comments: `<pattern>: <matched>/<present> files [<path:line>, …]`. A fact for later rules, not a list to fix. → `## Anti-patterns observed`

### Step 12: Recent activity
30 days of `git log`, 50 commits at most, and the new files: where the work is. → `## Recent activity`

### Step 13: Business
Invoke `extract-business-context` with `output_path = .claude/_extracted-business.md` and `extracted_codebase_path` = this file's content. Never before Steps 1 to 12: it reads their answers instead of asking the user. Add a link line.

### Step 14: Write
All sections, in this order, under the head in § Output format.

### Step 15: Check
1. Every cited path exists. 2. Modules has a row or a reason. 3. Every base with three dependents is there. 4. Data model has a row or a reason. 5. Every Step 9 line follows its form. 6. No claim is both uncited and unmarked; count found, inferred, unconfirmed.
7. **Coverage**: count `files_cited`, the different paths cited as found, and compare each section's `seen` and `present`; the rules are in `references/coverage.md`.

Checks 1 to 6 fail: redo the section once, then `[EXTRACTION-WEAK: <reason>]`. Check 7 fails: correct the marker and count again; that never makes a section weak and never stops the run.

## Output format

```markdown
# Codebase Extracted Overview
Generated: <ISO timestamp> by `/setup-project` Phase 2
Source: `extract-codebase-overview` skill
Consumed by: Phase 4.2-AUTHOR generators (every output that mentions paths / base classes / conventions reads this)
approved_by:          <!-- empty at generation — human reviewer stamps <name>@<iso> after reading; see phase-2-profile.md § Oracle approval -->
approved_hash:        <!-- body hash at approval — /setup-project-health check 9 prints the paste-ready stamp command -->
Provenance: every claim is [found: <path:line>] (citation = marker), [inferred: <basis>], or [unconfirmed] — per phase-2-profile.md § Provenance discipline
Coverage: <S>/<P> source files cited (<PP>%) — census <git-ls-files|find>@<short-sha>; per-package + per-section seen/present in ## Coverage

> ⚠ THIS FILE IS REGENERATED — never hand-edit. Hand-edits in companion files:
> - `ai/conventions.md` (the human-readable summary of `## Conventions` here)
> - `ai/business-domain.md` (the human-readable summary of `_extracted-business.md`)
```

Print: stack, counts (modules, bases, entities, controllers), signals, anti-patterns, `Provenance: <N> found / <N> inferred / <N> unconfirmed`, `Coverage: <S>/<P> … per member`, `Sampled sections:`, `Quality flags:`. Coverage is printed always, at 100% too, so a missing marker means something.

## Failure modes

- **No source files**: `## Stack` only, "extraction deferred until code exists".
- **More than 10,000 source files**: do not cut by depth, which drops the deepest layer. `~/.claude/scripts/rank-source-files.py <repo> --limit <budget> --format list`, highest first, and write in `walk_scope` `centrality-ranked, top <N> of <P>`. A stack it cannot read comes back all rank 0: go breadth first and say so.
- **No git**: no Step 12.
- **A file from an earlier run**: write the new one and add `## Diff vs prior`.
