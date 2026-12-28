# correctness-smell-scan: Ruby

Checked in October 2026: RuboCop 1.91. A class not listed has no rule here: read.

- **§1:** `Lint/Void`
- **§2:** `Lint/BinaryOperatorWithIdenticalOperands`, `Lint/AssignmentInCondition`, `Lint/FloatComparison`
- **§3:** `Lint/SharedMutableDefault`, `Style/MutableConstant`
- **§4:** `Lint/NumberConversion`, `Lint/BigDecimalNew`
- **§6:** `Rails/TimeZone`
- **§7:** `Lint/Debugger`
- `bundle exec rubocop --only Lint --format json`
