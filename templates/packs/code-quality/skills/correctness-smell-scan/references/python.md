# Rules and commands that find logic bugs: Python

Read the installed version and the enabled rules first; these were checked in October 2026: Ruff 0.16.10, mypy 2.4.0, pyright 1.1.414. Run installed tools only. An absent one is `NOT-RUN (<tool> not installed; to enable: <install command>)`, one that errors is `blocked`.

- **§1 discarded result:** none (grep 1b)
- **§2 equality, logic, regex:** `E711`, `F632`, `PLR1714`, `PLR0124`, `PLW0177`, `PLW1641`, `B034`
- **§3 shared or captured state:** `B006`, `B008`, `B023`, `B031`, `RUF012`, `PLW2901`
- **§4 numbers, bounds, order:** `RUF032`, `B905`, `PLE0643`
- **§5 switch, fallthrough:** mypy `exhaustive-match`; pyright `reportMatchNotExhaustive`
- **§6 time, locale, text:** `DTZ001` to `DTZ012`, `UP017`
- **§7 breakpoints:** `T100`

- `ruff check --select B,DTZ,PL,RUF,E711,F632,T100 --output-format json .`
