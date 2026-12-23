# assertion-strength-scan: JavaScript and TypeScript

## Jest 30

- **Case declaration · assertion shape:** `it` / `test` · `expect().toX`, supertest `.expect(status)`
- **Lint lane:** eslint-plugin-jest 29.16: `expect-expect`, `no-conditional-expect`, `valid-expect` (`alwaysAwait`), `valid-expect-in-promise`, `no-restricted-matchers`, `no-large-snapshots`, typed `no-unnecessary-assertion`, `valid-expect-with-promise`; `--max-warnings 0` (three rules are WARN in `recommended`)
- **Runtime switch:** `setupFilesAfterEnv` with `expect.hasAssertions()`; an un-awaited failing `.resolves` passes beside another file or under `--forceExit`

## Vitest

- **Case declaration · assertion shape:** same
- **Lint lane:** @vitest/eslint-plugin 1.6: `expect-expect` (error), `require-awaited-expect-poll`, `no-conditional-in-test`
- **Runtime switch:** `setupFiles` with `expect.hasAssertions()`; Vitest ≥ 5 fails an un-awaited `.resolves` / `expect.poll` natively, ≤ 4 does not

## Playwright

- **Case declaration · assertion shape:** `test` · web-first `await expect(locator)`
- **Lint lane:** eslint-plugin-playwright: `missing-playwright-await`, `prefer-web-first-assertions`, `expect-expect`
- **Runtime switch:** `forbidOnly: !!process.env.CI`

## TS, any runner

- **Lint lane:** `@typescript-eslint/no-floating-promises` on test globs (`void expect(…)` silences it: `ignoreVoid`)
