# suppression-scan: PHP

Checked in October 2026: PHPStan 2.2, Psalm 6.

- **Forms:** `@phpstan-ignore <id>`, `@phpstan-ignore-line`, `@psalm-suppress`
- **Re-run (the proof):** the tag deleted in a scratch copy
- **Unused or unexplained:** PHPStan `reportUnmatchedIgnoredErrors` (on by default); Psalm `findUnusedPsalmSuppress`
- **§3:** `phpstan-baseline.neon`, `ignoreErrors`, a lowered `level`
