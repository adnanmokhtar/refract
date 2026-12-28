# correctness-smell-scan: Python

Checked in October 2026: Ruff 0.16.10, mypy 2.4.0, pyright 1.1.414. A class not listed has no rule here: read.

- **§2:** `E711`, `F632`, `PLR1714`, `PLR0124`, `PLW0177`, `PLW1641`, `B034`
- **§3:** `B006`, `B008`, `B023`, `B031`, `RUF012`, `PLW2901`
- **§4:** `RUF032`, `B905`, `PLE0643`
- **§5:** mypy `exhaustive-match`; pyright `reportMatchNotExhaustive`
- **§6:** `DTZ001` to `DTZ012`, `UP017`
- **§7:** `T100`
- `ruff check --select B,DTZ,PL,RUF,E711,F632,T100 --output-format json .`
