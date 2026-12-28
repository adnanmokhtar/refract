# assertion-strength-scan: JavaScript and TypeScript

- **Jest 30.** Lint: eslint-plugin-jest 29.16: `expect-expect`, `no-conditional-expect`, `valid-expect` (`alwaysAwait`), `valid-expect-in-promise`, `no-restricted-matchers`, `no-large-snapshots`, typed `no-unnecessary-assertion` and `valid-expect-with-promise`, with `--max-warnings 0` (three are WARN in `recommended`). Strict: `expect.hasAssertions()` in `setupFilesAfterEnv`. An un-awaited failing `.resolves` passes beside another file or under `--forceExit`.
- **Vitest.** Lint: @vitest/eslint-plugin 1.6: `expect-expect` (error), `require-awaited-expect-poll`, `no-conditional-in-test`. Strict: `expect.hasAssertions()` in `setupFiles`. Vitest ≥ 5 fails an un-awaited `.resolves` or `expect.poll` by itself, ≤ 4 does not.
- **Playwright.** eslint-plugin-playwright: `missing-playwright-await`, `prefer-web-first-assertions`, `expect-expect`.
- **TypeScript, any runner.** `@typescript-eslint/no-floating-promises` on the test files; `void expect(…)` silences it (`ignoreVoid`).
