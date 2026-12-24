# How this stack suppresses, and how to see behind it: Python

Read the installed version and the enabled rules first; these were checked in October 2026: Ruff 0.16.10, mypy 2.4.0, pyright 1.1.414. Run installed tools only. An absent one is `NOT-RUN (<tool> not installed; to enable: <install command>)`, one that errors is `blocked`.

- **Inline forms:** `# noqa: X`, `# type: ignore[code]`, `# pyright: ignore[rule]`, `# pylint: disable=`
- **Unsuppressed re-run (the proof):** `ruff check --ignore-noqa <files>`; a `type: ignore` deleted in a scratch copy, then `mypy`
- **Unused / reason checks:** Ruff `RUF100` (unused), `PGH004` (blanket noqa), `PGH003` (blanket type: ignore); mypy `warn_unused_ignores`, error code `ignore-without-code`; pyright `reportUnnecessaryTypeIgnoreComment`
- **Config that silences (§3):** `ignore`, `extend-ignore`, `per-file-ignores`, `exclude`; mypy `disable_error_code`, `ignore_errors`
