# Tools that find unused and unreachable code: Ruby

Read the installed version and the enabled rules first; these were checked in October 2026. Run installed tools only. An absent one is `NOT-RUN (<tool> not installed; to enable: <install command>)`, one that errors is `blocked`.

- **§1 unused files / exports (whole program):** debride 1.15.2: `debride --rails --whitelist whitelist.txt app lib`
- **§3 unreachable / constant condition:** RuboCop `Lint/UnreachableCode`, `Lint/LiteralAsCondition`
- **Traps:** `before_action :symbol`, `send`, autoload
