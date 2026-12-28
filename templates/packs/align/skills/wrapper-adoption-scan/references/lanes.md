# Lanes, and what a search cannot see

A tool that is installed and runs is the rule's own verdict: take its JSON and skip the matching search. Absent: `blocked (<tool> not installed)`; the searches still run.

| Stack | Declared in | Run | Trap |
|---|---|---|---|
| JS / TS | ESLint `no-restricted-imports` (`paths`, `patterns`, `message`, `allowTypeImports`), boundaries entry points, Nx `enforce-module-boundaries`, depcruise `forbidden` | `node_modules/.bin/eslint -f json` without `--cache`; `depcruise --output-type json` | ESLint 10 reads only the flat config; the typescript-eslint copy of the rule is deprecated; boundaries 6 and 7 renamed rules, so a jump in counts is a rebaseline |
| Python | Ruff `TID251` `banned-api`; import-linter `forbidden` | `ruff check --select TID251 --no-cache --output-format json` | |
| Go | golangci-lint `depguard` | the project's own `golangci-lint run` | |
| Java / Kotlin | ArchUnit or Konsist tests | the project's test task | |
| .NET | `BannedSymbols.txt` | `dotnet build` | |
| Ruby | packwerk privacy and dependencies | `bin/packwerk check` | |
| PHP | deptrac | `vendor/bin/deptrac` | `qossmic/deptrac` is frozen: read which one is installed |

**The rule's own narrowing counts.** `importNames` and `importNamePattern` ban only those names; a `!` in a group lets one back in; an ESLint `paths` name matches one exact specifier, so `lib/plugin/x` is not `lib`.

**What the search misses, so read for it**
- A wrapper file that re-exports the raw module: read who imports that file.
- `const http = raw.create()` in a feature file: the import is the finding, the calls are its evidence.
- A gate put on by a route guard or a higher-order component: the tag count cannot see it.
- A reserved global reached as `window.fetch` or `globalThis.fetch`; a Vue component registered globally.
- By hand, every import form: named, default, `require`, `import()`, re-export, Python `from x import y`.

**The trigger of a gate** comes from the doc's own words. When it lists no verbs, use a button-like tag with a danger variant, or an `onClick` that names delete, remove, refund, destroy, revoke or purge.

An ast-grep rule states the prop and gate checks exactly (`jsx_opening_element` named W without `jsx_attribute` P; not inside the gate). Test it on one good and one bad case first.

`--online` installs only into `$RUN/tools`. Before any tool: `DO_NOT_TRACK=1 CI=true`.
