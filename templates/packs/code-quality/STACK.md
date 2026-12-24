# Code-quality pack: what it assumes about the stack

- A **type checker**, a **linter** and a **formatter**, run in CI at error level.
- A **test runner**, and a coverage tool. The proofs are tests that fail first.
- A **reachability tool** and a **clone tool**, where the stack has one.

Without them the pack still runs, and says which part was `not run`. Examples use `<ext>` and short pseudocode: use your project's own names from `_extracted-idioms.md`.

## What catches each class, per stack

Read from the tools' own documentation on 2026-10-05. Confirm against your lockfile. A rule at **error in CI** owns its class (`precedents/code-quality.md` § 2). A tool that errors is `blocked`, never quiet. This lists what exists, not what a project must adopt.

| Stack | Correctness + error handling (`error-handling-scan`, `correctness-smell-scan`) | Types (`type-safety-scan`) | Suppressions: unused / reason checks (`suppression-scan`) | Dead code (`dead-code-scan`) | Clones (`duplication-scan`) | Graph + complexity (`architectural-diagnosis`) |
|---|---|---|---|---|---|---|
| TS / JS | ESLint 10.12 core + typescript-eslint 8.71: the async rules (`no-floating-promises`, `no-misused-promises`) are **type-aware only** (`projectService`) | tsc `strict`, `noUncheckedIndexedAccess`; `type-coverage` ratchet | `reportUnusedDisableDirectives` (defaults to `warn` in flat config), `eslint-comments/require-description`, `ban-ts-comment` | knip 6.39.0 (dependencies installed); `ts-prune` is superseded | jscpd 5.4.0 with `--fail-on-empty` | dependency-cruiser 18.5.0; lizard 1.24.0 |
| Python | Ruff 0.16.10 (`BLE001`, `B904`, `RUF006`, `DTZ`, `B023`…) | mypy 2.4.0 `--strict` or pyright 1.1.414 strict | Ruff `RUF100`, `PGH003`, `PGH004`; mypy `warn_unused_ignores` | vulture 2.16 + whitelist | pylint 4.1.2 `duplicate-code` (Ruff has no R0801) | import-linter 2.15; Ruff `C901` |
| Go | golangci-lint v2.14 (`errcheck`, `errorlint`, `bodyclose`, `exhaustive`); `go test -race` | `forcetypeassert`; nilaway as a candidate generator | `nolintlint` (`require-explanation`, `require-specific`) | `deadcode`; staticcheck `U1000` | `dupl` | go-arch-lint 1.19.0; `gocyclo`, `gocognit` |
| JVM | Error Prone 2.50 (checks default to WARNING), SpotBugs 4.10, detekt 1.23 **with type resolution** | javac `-Xlint:unchecked,rawtypes -Werror`; NullAway 0.14.2 | none built in: the annotation deleted in a scratch copy is the proof | PMD / detekt unused-private rules; public members stay Investigate | PMD CPD 7.28.0 (`pmd cpd`) | ArchUnit 1.5.1; PMD / detekt metrics |
| C# | Roslyn CA rules, VS Threading 18.7 (`CS4014`, `VSTHRD110`, `CA2012`) | `<Nullable>enable</Nullable>` + nullable warnings as errors | IDE0079 | IDE0051 / IDE0052 / IDE0060 | PMD CPD | ArchUnitNET 0.13.4; CA1502 / CA1506 |
| Ruby | RuboCop 1.91 (`Lint/*`) | Sorbet `# typed:` sigils | `Lint/RedundantCopDisableDirective` | debride 1.15.2 | flay 2.14.4 | packwerk 3.3.1; RuboCop `Metrics/*` |
| PHP | PHPStan 2.2 (+ strict-rules) | PHPStan level max / Psalm 6 | `reportUnmatchedIgnoredErrors` (on by default); Psalm `findUnusedPsalmSuppress` | shipmonk/dead-code-detector 1.4.2 | jscpd or PMD CPD (phpcpd is archived) | deptrac 4.7.2; PHPMD 3.0.0 |
| Rust | clippy (`let_underscore_future`, `await_holding_lock`, `float_cmp`) | clippy `unwrap_used` (restriction, opt-in) | `allow_attributes_without_reason`; `#[expect]` warns when unfulfilled | rustc `dead_code` (crate-private only) | jscpd | `cargo modules`; clippy |

**The warning trap.** An installed tool is a control only when CI fails on it. A recommended set without `--max-warnings 0` (`-Werror`, `-warnaserror`, `-D warnings`) looks clean while correctness rules warn and ship. Measured cases: Error Prone, detekt without type resolution, ESLint's unused-directive report, plain typescript-eslint `recommended`, which has no type-aware rule (`precedents/code-quality.md` § 76, § 81, § 82). `suppression-scan` §3 reports them.

## Where the detail is

Rule ids and traps per stack: `skills/<detector>/references/<ts|python|go|jvm|dotnet|ruby|php|rust>.md`. Clone tools: `skills/duplication-scan/references/clone-tools.md`. Import graph tools: `skills/architectural-diagnosis/references/graph-tools.md`.

A project's own commands are in `ai/stack.md` § Scripts and its primitives in `.claude/codebase-profile.md`. When they are missing, a stack check is reported as **not run**: a review that could not find the test command has not shown that tests pass.
