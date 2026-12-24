# suite-execution-scan: JavaScript and TypeScript

## Jest 30

- **Collected-list oracle:** `npx --no jest --listTests --config <cfg>`
- **Focus / skip guard:** no runtime guard: eslint-plugin-jest `no-focused-tests` (error), `no-disabled-tests` (warn) with `--max-warnings 0`
- **Masking switches to look for:** `--passWithNoTests`, `--forceExit` (an un-awaited failing assertion passes under it)
- **Retry and its flaky gate:** `jest.retryTimes(n)`; no flaky gate

## Vitest

- **Collected-list oracle:** `npx --no vitest list --filesOnly`
- **Focus / skip guard:** `allowOnly` (read the version's default and the CI env); @vitest/eslint-plugin `no-focused-tests`
- **Masking switches to look for:** `--passWithNoTests`
- **Retry and its flaky gate:** `retry`, `--retry`; no flaky gate

## Playwright 1.63

- **Collected-list oracle:** `npx --no playwright test --list`
- **Focus / skip guard:** `forbidOnly: !!process.env.CI`
- **Retry and its flaky gate:** `retries` + `--fail-on-flaky-tests`

## Mocha

- **Collected-list oracle:** `mocha --dry-run`
- **Focus / skip guard:** `--forbid-only --forbid-pending`
- **Retry and its flaky gate:** `this.retries(n)`
