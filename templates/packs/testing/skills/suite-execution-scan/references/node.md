# suite-execution-scan: JavaScript and TypeScript

- **Jest 30.** List: `npx --no jest --listTests --config <cfg>`. No runtime focus guard: eslint-plugin-jest `no-focused-tests` (error), `no-disabled-tests` (warn) with `--max-warnings 0`. Mask: `--passWithNoTests`, `--forceExit`. `jest.retryTimes(n)` has no flaky gate.
- **Vitest.** List: `npx --no vitest list --filesOnly`. Focus: `allowOnly` (read the version's default and the CI env); @vitest/eslint-plugin `no-focused-tests`. Mask: `--passWithNoTests`. `retry` has no flaky gate.
- **Playwright 1.63.** List: `npx --no playwright test --list`. Focus: `forbidOnly: !!process.env.CI`. `retries` with `--fail-on-flaky-tests`.
- **Mocha.** List: `mocha --dry-run`. Focus: `--forbid-only --forbid-pending`. Retry: `this.retries(n)`.
