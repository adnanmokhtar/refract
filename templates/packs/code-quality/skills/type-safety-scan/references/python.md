# Checker rules and commands that find type escapes: Python

Read the installed version and the enabled rules first; these were checked in October 2026: mypy 2.4.0, pyright 1.1.414, Ruff 0.16.10. Run installed tools only. An absent one is `NOT-RUN (<tool> not installed; to enable: <install command>)`, one that errors is `blocked`.

- **§1 unchecked cast:** `cast()` by reading; pyright strict `reportUnknown*`
- **§2 non-null assertion:** pyright `reportOptionalMemberAccess` / `Subscript` / `Call`; mypy `union-attr`
- **§3 strictness:** `mypy --strict`; pyright `typeCheckingMode: "strict"`
- **§4 escape type on the surface:** Ruff `ANN401`
- **Ratchet:** mypy `warn_unused_ignores`

- `mypy --strict <pkg>`
- `npx --no pyright --outputjson`
