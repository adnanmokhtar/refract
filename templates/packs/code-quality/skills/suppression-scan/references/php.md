# How this stack suppresses, and how to see behind it: PHP

Read the installed version and the enabled rules first; these were checked in October 2026: PHPStan 2.2, Psalm 6. Run installed tools only. An absent one is `NOT-RUN (<tool> not installed; to enable: <install command>)`, one that errors is `blocked`.

- **Inline forms:** `@phpstan-ignore <id>`, `@phpstan-ignore-line`, `@psalm-suppress`
- **Unsuppressed re-run (the proof):** the tag deleted in a scratch copy
- **Unused / reason checks:** PHPStan `reportUnmatchedIgnoredErrors` (on by default); Psalm `findUnusedPsalmSuppress`
- **Config that silences (§3):** `phpstan-baseline.neon`, `ignoreErrors`, a lowered `level`
