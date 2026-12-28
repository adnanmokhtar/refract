# suppression-scan: Go

Checked in October 2026: golangci-lint v2.14.

- **Forms:** `//nolint:<linters> // reason`
- **Re-run (the proof):** the directive deleted in a scratch copy, then `golangci-lint run`
- **Unused or unexplained:** `nolintlint` with `require-explanation: true`, `require-specific: true`, `allow-unused: false`
- **§3:** `linters.disable`, `exclusions.rules`, `exclusions.presets`: `std-error-handling` hides unchecked `Close` / `os.Remove` (`precedents/code-quality.md § 77`)
