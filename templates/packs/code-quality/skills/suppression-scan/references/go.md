# How this stack suppresses, and how to see behind it: Go

Read the installed version and the enabled rules first; these were checked in October 2026: golangci-lint v2.14. Run installed tools only. An absent one is `NOT-RUN (<tool> not installed; to enable: <install command>)`, one that errors is `blocked`.

- **Inline forms:** `//nolint:<linters> // reason`
- **Unsuppressed re-run (the proof):** the directive deleted in a scratch copy, then `golangci-lint run`
- **Unused / reason checks:** `nolintlint` with `require-explanation: true`, `require-specific: true`, `allow-unused: false`
- **Config that silences (§3):** `linters.disable`, `exclusions.rules`, `exclusions.presets`: `std-error-handling` hides unchecked `Close` / `os.Remove` (`precedents/code-quality.md § 77`)
