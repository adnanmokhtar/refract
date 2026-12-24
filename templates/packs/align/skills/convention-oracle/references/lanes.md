# Lanes: what each stack's config declares

Open this for a stack you do not know, or when `gates.tsv` prints a line. The map reads configs without running them; when the project's own tool is installed, the resolved config is the truth. Versions come from `versions.tsv` (the lockfile), never from memory.

| Stack | Read | Resolve with the project's own tool | Trap |
|---|---|---|---|
| JS / TS | `eslint.config.*` rules, files, ignores; `no-restricted-imports`; boundaries elements; `.stylelintrc*`, `stylelint.config.*`; `.ls-lint.yml`; `.dependency-cruiser.*` `forbidden`; `tsconfig*.json`; `package.json` `exports` | `node_modules/.bin/eslint --print-config <file>`, one file per scope; `stylelint --print-config <file>` | ESLint 10 reads only the flat config, so an `.eslintrc*` beside it is dead (AL-31). TypeScript 7 without the `@typescript/typescript6` alias: typed rules are NOT RUN. boundaries 6 uses `dependencies`, 7 uses `policies` |
| Python | `pyproject.toml` or `ruff.toml` `select`, `extend-ignore`, `per-file-ignores`, `banned-api`; `.importlinter` contracts | `ruff check --no-cache --show-settings <file>` | without `--no-cache` Ruff writes into the project |
| Go | `.golangci.yml` depguard | `golangci-lint config` | the version 2 schema differs |
| Java / Kotlin | ArchUnit or Konsist tests, detekt, Checkstyle | the project's test or lint task | a `FreezingArchRule` store is a baseline |
| .NET | `.editorconfig` naming, `BannedSymbols.txt` | `dotnet build` with `EnforceCodeStyleInBuild` | only the IDE1006 severity counts at build |
| Ruby / PHP | `.rubocop.yml`, packwerk `package.yml`; `deptrac.yaml`, `phpstan.neon` | `rubocop --show-cops`; `vendor/bin/deptrac` | packwerk needs `strict` |
| Docs | the `ai/` docs, ADRs (`docs/adr`, `doc/adr`, `docs/decisions`, `ai/decisions`), CONTRIBUTING, design-system docs, the glossary, the "must" and "never" lines of `CLAUDE.md` and `ai/patterns/` | — | an ADR counts only when accepted; `frozen-until=` is an exception |
| CI | `run:` and `script:` steps of GitHub, GitLab, Azure, Circle, Bitbucket; package scripts, `turbo run`, `pnpm -r`, `nx run-many`, `lerna run` and `--filter` followed to each package's own script | — | CI that lints through turbo or `pnpm -r` still lints |

`eslint --rule '{"<id>": "error"}'` keeps the scope the config gives the rule. When `rules.tsv` shows options, pass them too: `{"<id>": ["error", <options>]}`.

Naming ratios (group 4): the ledger prints `k candidates in f files`; the share is distinct files `f` over the files the rule matched.

Before any tool: `DO_NOT_TRACK=1 CI=true`. Never `npx -y`. With `--online`, install only into `$RUN/tools`.
