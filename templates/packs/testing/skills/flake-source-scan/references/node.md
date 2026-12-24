# flake-source-scan: JavaScript and TypeScript

## Jest 30

- **Freeze clock / zone:** `jest.useFakeTimers()` + `jest.setSystemTime(…)`; `TZ=…` on the command
- **Seed and order:** `--randomize --seed=N` (within a file); cross-file: `jest -i a.test.ts b.test.ts`
- **Network guard:** nock `disableNetConnect()`, MSW `onUnhandledRequest: 'error'`
- **Leak / race oracle:** `--detectOpenHandles` (runs in band)
- **Repeat:** no built-in repeat: a shell loop of `npx --no jest --ci -t '<name>' <file>`

## Vitest 4 / 5

- **Freeze clock / zone:** `vi.useFakeTimers()` + `vi.setSystemTime(…)`
- **Seed and order:** `--sequence.shuffle --sequence.seed=N`; cross-file leaks only with `isolate: false`
- **Network guard:** as Jest
- **Leak / race oracle:** `--reporter=hanging-process`
- **Repeat:** no repeat flag (4.1 stops on `--repeats`): a shell loop of `npx --no vitest run <file> --retry=0`, or `{ repeats: N }` on the test

## Playwright 1.63 / Cypress 16

- **Freeze clock / zone:** `TZ=…` on the run
- **Seed and order:** no order flag; `--workers`, `--shard` change neighbours
- **Network guard:** `page.route` / `cy.intercept`
- **Repeat:** `--repeat-each=N --retries=0 --fail-on-flaky-tests` · a loop for Cypress
