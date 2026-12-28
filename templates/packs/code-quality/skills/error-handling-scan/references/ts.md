# error-handling-scan: TypeScript, JavaScript

Checked in October 2026: ESLint 10.12, typescript-eslint 8.71. A class not listed has no rule here: read.

- **§1 to §3:** core `no-empty` (catch blocks), `no-useless-catch`
- **§4:** **type-aware only** (`projectService`): `@typescript-eslint/no-floating-promises`, `no-misused-promises`, `await-thenable`, `return-await`; core `no-async-promise-executor`
- **§5 to §6:** core `preserve-caught-error` (ESLint ≥ 9.35), `no-unsafe-finally`; `@typescript-eslint/only-throw-error`
- **Proof at run time:** `--unhandled-rejections=strict`; Jest `--detectOpenHandles`
- Plain `recommended` of typescript-eslint has no type-aware rule. Not type-aware yet: put a scratch flat config beside `eslint.config.*` that spreads the project's array, adds `languageOptions: { parserOptions: { projectService: true } }` and the four async rules at error; run `npx --no eslint -c <scratch> --format json <roots>`; delete it and check `git status --porcelain`. An error from that run is `blocked`.
- The whole suite once with `NODE_OPTIONS=--unhandled-rejections=strict` finds unobserved rejections in bulk.
