# coverage-gap: JavaScript and TypeScript

All write `coverage/lcov.info`.

- **Vitest 5:** `vitest run --coverage --coverage.reporter=lcov --coverage.reporter=cobertura --coverage.include='src/**'`. The default reporters have no lcov; the default `include` is imported files only.
- **Jest 30:** `jest --coverage --coverageReporters=lcov --coverageReporters=cobertura --collectCoverageFrom='src/**/*.{ts,tsx,js}'`. **Never `--changedSince`** here: it runs only the tests its static import graph relates to the change, so a line pinned by an unrelated or e2e test reads 0.
- **c8 (node:test, mocha):** `c8 --all --src src --reporter=lcov node --test`. Without `--all`, untested files vanish.
