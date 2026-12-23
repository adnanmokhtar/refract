# Lanes: where each stack silences and counts

| Stack | Inline | Baseline or ratchet | Trap |
|---|---|---|---|
| JS / TS | `eslint-disable… <rule> -- reason`, `biome-ignore <rule>: reason`, `ast-grep-ignore` | `eslint-suppressions.json` `{file: {rule: {count}}}` (rules at `error` only), `eslint.seatbelt.tsv`, `.eslint-bulk-suppressions.json`, `.dependency-cruiser-known-violations.json`, the project's own `*-baseline.json` and `*ratchet*.json`, ceilings inside a test | ESLint 10 ignores `.eslintrc*`. boundaries 6: `element-types` became `dependencies`; 7: `rules` became `policies`, and old disables turn into unused-directive errors. unicorn 65 also checks folders |
| CSS | `stylelint-disable <rule> -- reason` | none built in: a count per rule and file | `reportDescriptionlessDisables` is off unless set |
| Python | `# noqa: TID251`, `# noqa: N802` | `# noqa` counts per code; import-linter `ignore_imports` | `extend-ignore` and `per-file-ignores` per package; `RUF100` flags unused `noqa` |
| Go | `//nolint:depguard // reason` | `--new-from-merge-base` hides old issues | a moved file shows all as new |
| Java / Kotlin | `@SuppressWarnings`, `@Suppress` | `archunit_store/`, detekt `baseline.xml` | detekt 2 cannot read a version 1 baseline |
| .NET | `#pragma warning disable IDE1006` | `GlobalSuppressions.cs` | |
| Ruby / PHP | `# rubocop:disable Naming/…`, `@phpstan-ignore` | `package_todo.yml`, `.rubocop_todo.yml`, `phpstan-baseline.neon`, `psalm-baseline.xml` | |
| API specs | Spectral `overrides` | `.redocly.lint-ignore.yaml` | |

To see what a disable hides, in a scratch copy: `eslint --no-inline-config -f json <file>`; `ruff check --ignore-noqa --no-cache <file>`. To see a package's real config: `eslint --print-config <file in it>`. Only project-local binaries, with `DO_NOT_TRACK=1 CI=true`; never `npx -y`.
