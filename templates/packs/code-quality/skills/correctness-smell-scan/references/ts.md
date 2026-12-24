# Rules and commands that find logic bugs: TypeScript and JavaScript

Read the installed version and the enabled rules first; these were checked in October 2026: ESLint 10.12, typescript-eslint 8.71, react-hooks 7.1.1. Run installed tools only. An absent one is `NOT-RUN (<tool> not installed; to enable: <install command>)`, one that errors is `blocked`.

- **§1 discarded result:** ts-eslint `no-unused-expressions`
- **§2 equality, logic, regex:** core `eqeqeq` (`{"null":"ignore"}`), `use-isnan`, `no-self-compare`, `no-constant-binary-expression`, `no-cond-assign`, `no-dupe-else-if`, `no-misleading-character-class`; type-aware `no-unsafe-enum-comparison`
- **§3 shared or captured state:** `no-loop-func`, `no-param-reassign` (`{props:true}`); react-hooks `exhaustive-deps`, `immutability`
- **§4 numbers, bounds, order:** `radix`, `no-loss-of-precision`, `for-direction`; type-aware `require-array-sort-compare`
- **§5 switch, fallthrough:** type-aware `switch-exhaustiveness-check`; core `no-fallthrough`
- **§6 time, locale, text:** none (greps 6a, 6e)
- **§7 breakpoints:** `no-debugger`

- `npx --no eslint . --max-warnings=0 -f json`
- typescript-eslint `recommended` runs no type-aware rule: `switch-exhaustiveness-check`, `require-array-sort-compare` and `no-unsafe-enum-comparison` need a scratch config.
- `eslint-plugin-sonarjs` and `eslint-plugin-unicorn` add rules for §1, §2 and §4: run them where the project has them. sonarjs has its own source-available licence: cite its rule ids, never copy its docs.
