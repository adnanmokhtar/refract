# Lanes: naming tools per stack

A tool that runs is the rule's own verdict; `name-check.py` covers doc rules and every stack whose tool is absent (`blocked (<tool> not installed)`). Only project-local binaries; never `npx -y`.

| Stack | Rule | Run | Trap |
|---|---|---|---|
| Files and folders, any stack | `.ls-lint.yml` | `node_modules/.bin/ls-lint` from the root | a deeper folder key replaces its parents for the whole subtree |
| JS / TS | `check-file/*-naming-convention`, `unicorn/filename-case`, `@typescript-eslint/naming-convention` | `node_modules/.bin/eslint -f json` without `--cache` | unicorn 65 and later also checks folders: a jump after the bump is a rebaseline. `naming-convention` with `types` needs type information: on TypeScript 7 without the TS 6 alias it is NOT RUN |
| Vue / Svelte / Angular | the same rules, `vue/component-definition-name-casing`, `vue/multi-word-component-names` | as above | `App.vue`, `+page.svelte`, `*.component.ts` are framework names |
| Python | Ruff `N8xx` | `ruff check --no-cache --select N --output-format concise` | |
| Go | revive `var-naming` | the project's own `golangci-lint run` | |
| Java / Kotlin | Checkstyle, detekt, ArchUnit, Konsist | the project's lint or test task | detekt 2 needs a new baseline |
| .NET | `.editorconfig` `dotnet_naming_rule.*` | `dotnet build` with `EnforceCodeStyleInBuild` | only the IDE1006 severity counts at build |
| Ruby / PHP | RuboCop `Naming/*`; PHP_CodeSniffer | `rubocop --only Naming`; `vendor/bin/phpcs` | |

`name-check.py`: `--files=<list>` (or `--files=-` on a pipe; it never reads stdin on its own), `--skeleton` for placement, `--census` for AL-02, `--rule=<spec>` for a rule read by hand, `--all` to show exempt names.

`ai/modules.md` may write paths from the root or from its section heading; both are tried before a module counts as absent.
