# Tools that find unused and unreachable code: TypeScript and JavaScript

Read the installed version and the enabled rules first; these were checked in October 2026. Run installed tools only. An absent one is `NOT-RUN (<tool> not installed; to enable: <install command>)`, one that errors is `blocked`.

- **§1 unused files / exports (whole program):** knip 6.39.0: `npx --no knip --reporter json` (add `--production` to drop test and dev entries; `--include files,exports,types` to narrow). `ts-prune` is superseded: its last npm release is 0.10.3, from 2022-05
- **§3 unreachable / constant condition:** ESLint `no-unreachable`, `no-constant-condition`, `no-constant-binary-expression`, run with the project's own config plus `--rule` overrides; `tsc --noEmit` with `allowUnreachableCode: false` (TS7027) and `noUnusedLocals`
- **Traps:** knip needs the dependencies **installed**: a `Error loading <config>` line means a plugin's entries are missing and every file it would have found looks unused, so that run is `blocked`. Never `--include-entry-exports` on a library. ESLint 10.12 rejects `--no-eslintrc`. Its flat-config replacement `--no-config-lookup` drops the TS parser too, so keep the project config
