# test-double-scan: JavaScript and TypeScript

## TS / JS (Jest 30, Vitest 4 / 5)

- **Checked double:** `jest.Mocked<T>`, `vi.mocked(…)`, a literal checked with `satisfies Partial<T>` before any cast
- **Unchecked shape:** `{ … } as unknown as T`, `as any` into a constructor or a Nest `useValue`; `jest.mock` of the SUT's module
- **Real engine / real dependency:** Testcontainers node 12.2.0; PGlite 0.5.8 (real Postgres SQL, one connection)
- **Schema-checked HTTP mock:** openapi-msw 2.1.0 typed handlers; `prism proxy openapi.yaml <url> --errors` (Prism 5.16.0); MSW 3.0.2 is a new major; re-check handler APIs
