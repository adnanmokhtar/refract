# How this stack suppresses, and how to see behind it: TypeScript and JavaScript

Read the installed version and the enabled rules first; these were checked in October 2026: ESLint 10.12, typescript-eslint 8.71. Run installed tools only. An absent one is `NOT-RUN (<tool> not installed; to enable: <install command>)`, one that errors is `blocked`.

- **Inline forms:** `// eslint-disable-next-line <rules> -- reason`, `/* eslint-disable */`, `@ts-ignore`, `@ts-expect-error`
- **Unsuppressed re-run (the proof):** `npx --no eslint --no-inline-config -f json <files>` against a normal run (the difference is the hidden set); `@ts-ignore` deleted in a scratch copy, then `npx --no tsc --noEmit`
- **Unused / reason checks:** `--report-unused-disable-directives-severity error` (flat config `linterOptions.reportUnusedDisableDirectives` defaults to `warn`); `@eslint-community/eslint-comments` `no-unlimited-disable`, `require-description`; `@typescript-eslint/ban-ts-comment`
- **Config that silences (§3):** a rule at `off` / `warn`, `ignores`, a `files` glob, bulk suppressions in `eslint-suppressions.json` (`--prune-suppressions`)
