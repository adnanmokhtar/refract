# suppression-scan: Python

Checked in October 2026: Ruff 0.16.10, mypy 2.4.0, pyright 1.1.414.

- **Forms:** `# noqa: X`, `# type: ignore[code]`, `# pyright: ignore[rule]`, `# pylint: disable=`
- **Re-run (the proof):** `ruff check --ignore-noqa <files>`; a `type: ignore` deleted in a scratch copy, then `mypy`
- **Unused or unexplained:** Ruff `RUF100` (unused), `PGH004` (blanket noqa), `PGH003` (blanket type: ignore); mypy `warn_unused_ignores`, error code `ignore-without-code`; pyright `reportUnnecessaryTypeIgnoreComment`
- **§3:** `ignore`, `extend-ignore`, `per-file-ignores`, `exclude`; mypy `disable_error_code`, `ignore_errors`
