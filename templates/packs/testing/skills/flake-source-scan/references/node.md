# flake-source-scan: JavaScript and TypeScript

- **Zone:** `TZ=…` on the command. **Network guard:** nock `disableNetConnect()`, MSW `onUnhandledRequest: 'error'`; in the browser `page.route`, `cy.intercept`.
- **Jest 30.** Order: `--randomize --seed=N` shuffles within a file only; across files `jest -i a.test.ts b.test.ts`. Handles: `--detectOpenHandles` (runs in band). No built-in repeat: a shell loop of `npx --no jest --ci -t '<name>' <file>`.
- **Vitest 4 / 5.** Order: `--sequence.shuffle --sequence.seed=N`; files leak into each other only with `isolate: false`. Handles: `--reporter=hanging-process`. No repeat flag (4.1 stops on `--repeats`): a loop of `npx --no vitest run <file> --retry=0`, or `{ repeats: N }` on the test.
- **Playwright 1.63, Cypress 16.** No order flag; `--workers` and `--shard` change the neighbours. Repeat: `--repeat-each=N --retries=0 --fail-on-flaky-tests`; a loop for Cypress.
