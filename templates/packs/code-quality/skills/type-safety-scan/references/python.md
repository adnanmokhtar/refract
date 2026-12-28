# type-safety-scan: Python

Checked in October 2026: mypy 2.4.0, pyright 1.1.414, Ruff 0.16.10.

- **§1:** `cast()` by reading; pyright strict `reportUnknown*`
- **§2:** pyright `reportOptionalMemberAccess` / `Subscript` / `Call`; mypy `union-attr`
- **§3:** `mypy --strict`; pyright `typeCheckingMode: "strict"`
- **§4:** Ruff `ANN401`
- **Ratchet:** mypy `warn_unused_ignores`
- `mypy --strict <pkg>`
- `npx --no pyright --outputjson`
