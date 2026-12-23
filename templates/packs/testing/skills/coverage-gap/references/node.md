# coverage-gap: JavaScript and TypeScript

## Vitest 5

- **Producer: every source file, branches on:** `vitest run --coverage --coverage.reporter=lcov --coverage.reporter=cobertura --coverage.include='src/**'`
- **Report:** `coverage/lcov.info`
- **Trap:** default reporters have no lcov; default `include` is imported files only

## Jest 30

- **Producer: every source file, branches on:** `jest --coverage --coverageReporters=lcov --coverageReporters=cobertura --collectCoverageFrom='src/**/*.{ts,tsx,js}'`
- **Report:** `coverage/lcov.info`
- **Trap:** **never `--changedSince`** for coverage: it runs only the tests its static import graph relates to the change, so a line pinned by an unrelated or e2e test reads 0

## c8 (node:test, mocha)

- **Producer: every source file, branches on:** `c8 --all --src src --reporter=lcov node --test`
- **Report:** `coverage/lcov.info`
- **Trap:** `--all` or untested files vanish
