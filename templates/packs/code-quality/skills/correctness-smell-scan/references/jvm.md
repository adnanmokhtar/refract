# correctness-smell-scan: Java, Kotlin

Checked in October 2026: Error Prone 2.50, SpotBugs 4.10.4, detekt 1.23. A class not listed has no rule here: read.

- **§1:** EP `CheckReturnValue`, `ReturnValueIgnored`, `ArgumentSelectionDefectChecker`; SpotBugs `RV_RETURN_VALUE_IGNORED*`
- **§2:** EP `ReferenceEquality`, `BoxedPrimitiveEquality`, `BigDecimalEquals`, `EqualsHashCode`, `OperatorPrecedence`
- **§3:** SpotBugs `EI_EXPOSE_REP*`, `IS2_INCONSISTENT_SYNC`
- **§4:** EP `IntLongMath`, `BigDecimalLiteralDouble`, `ComparisonContractViolated`
- **§5:** EP `MissingCasesInEnumSwitch`, `FallThrough`; detekt `ElseCaseInsteadOfExhaustiveWhen`
- **§6:** EP `JavaTimeDefaultTimeZone`, `MisusedWeekYear`, `StringCaseLocaleUsage`; detekt `ImplicitDefaultLocale`
- `./gradlew spotbugsMain`
- detekt without type resolution skips most of its bug rules.
