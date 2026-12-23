# Checker rules and commands that find type escapes: TypeScript and JavaScript

Read the installed version and the enabled rules first; these were checked in October 2026: tsc 5.x, typescript-eslint 8.71. Run installed tools only. An absent one is `NOT-RUN (<tool> not installed; to enable: <install command>)`, one that errors is `blocked`.

- **§1 unchecked cast:** `consistent-type-assertions`, `no-unsafe-assignment` / `-member-access` / `-return` / `-argument` (type-aware)
- **§2 non-null assertion:** `no-non-null-assertion`, `no-unnecessary-condition` (type-aware)
- **§3 strictness:** `strict`, `noUncheckedIndexedAccess`, `exactOptionalPropertyTypes`
- **§4 escape type on the surface:** `no-explicit-any`
- **Ratchet:** `npx --no type-coverage --at-least <base %> --strict --detail --ignore-catch` (2.30.3)

- `npx --no tsc --noEmit -p <tsconfig>`, with the strict flag on in a scratch config that extends the project's.
