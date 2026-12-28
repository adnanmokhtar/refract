# dead-code-scan: Ruby

Checked in October 2026.

- **§1:** debride 1.15.2: `debride --rails --whitelist whitelist.txt app lib`
- **§3:** RuboCop `Lint/UnreachableCode`, `Lint/LiteralAsCondition`
- **Traps:** `before_action :symbol`, `send`, autoload
