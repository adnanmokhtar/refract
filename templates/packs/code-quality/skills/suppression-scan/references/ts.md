# suppression-scan: TypeScript, JavaScript

Checked in October 2026: ESLint 10.12, typescript-eslint 8.71.

- **Forms:** `// eslint-disable-next-line <rules> -- reason`, `/* eslint-disable */`, `@ts-ignore`, `@ts-expect-error`
- **Re-run (the proof):** `npx --no eslint --no-inline-config -f json <files>` against a normal run (the difference is the hidden set); `@ts-ignore` deleted in a scratch copy, then `npx --no tsc --noEmit`
- **Unused or unexplained:** `--report-unused-disable-directives-severity error` (flat config `linterOptions.reportUnusedDisableDirectives` defaults to `warn`); `@eslint-community/eslint-comments` `no-unlimited-disable`, `require-description`; `@typescript-eslint/ban-ts-comment`
- **§3:** a rule at `off` / `warn`, `ignores`, a `files` glob, bulk suppressions in `eslint-suppressions.json` (`--prune-suppressions`)
