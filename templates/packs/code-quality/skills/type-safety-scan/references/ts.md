# type-safety-scan: TypeScript, JavaScript

Checked in October 2026: tsc 5.9 and 7.1, typescript-eslint 8.71.

- **§1:** `consistent-type-assertions`, `no-unsafe-assignment` / `-member-access` / `-return` / `-argument` (type-aware)
- **§2:** `no-non-null-assertion`, `no-unnecessary-condition` (type-aware)
- **§3:** `strict`, `noUncheckedIndexedAccess`, `exactOptionalPropertyTypes`. A config that does not set `strict` is **off** on TypeScript 5 and **on** on 7: read the version first
- **§4:** `no-explicit-any`
- **Ratchet:** `npx --no type-coverage --at-least <base %> --strict --detail --ignore-catch` (2.30.3)
- `npx --no tsc --noEmit -p <tsconfig>`, with the strict flag on in a scratch config that extends the project's.
