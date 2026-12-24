# Rules and commands that find logic bugs: Ruby

Read the installed version and the enabled rules first; these were checked in October 2026: RuboCop 1.91. Run installed tools only. An absent one is `NOT-RUN (<tool> not installed; to enable: <install command>)`, one that errors is `blocked`.

- **§1 discarded result:** `Lint/Void`
- **§2 equality, logic, regex:** `Lint/BinaryOperatorWithIdenticalOperands`, `Lint/AssignmentInCondition`, `Lint/FloatComparison`
- **§3 shared or captured state:** `Lint/SharedMutableDefault`, `Style/MutableConstant`
- **§4 numbers, bounds, order:** `Lint/NumberConversion`, `Lint/BigDecimalNew`
- **§5 switch, fallthrough:** no rule: the script's group and reading
- **§6 time, locale, text:** `Rails/TimeZone`
- **§7 breakpoints:** `Lint/Debugger`

- `bundle exec rubocop --only Lint --format json`
