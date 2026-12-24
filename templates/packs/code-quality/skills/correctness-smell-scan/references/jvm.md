# Rules and commands that find logic bugs: Java and Kotlin

Read the installed version and the enabled rules first; these were checked in October 2026: Error Prone 2.50, SpotBugs 4.10.4, detekt 1.23. Run installed tools only. An absent one is `NOT-RUN (<tool> not installed; to enable: <install command>)`, one that errors is `blocked`.

- **§1 discarded result:** EP `CheckReturnValue`, `ReturnValueIgnored`, `ArgumentSelectionDefectChecker`; SpotBugs `RV_RETURN_VALUE_IGNORED*`
- **§2 equality, logic, regex:** EP `ReferenceEquality`, `BoxedPrimitiveEquality`, `BigDecimalEquals`, `EqualsHashCode`, `OperatorPrecedence`
- **§3 shared or captured state:** SpotBugs `EI_EXPOSE_REP*`, `IS2_INCONSISTENT_SYNC`
- **§4 numbers, bounds, order:** EP `IntLongMath`, `BigDecimalLiteralDouble`, `ComparisonContractViolated`
- **§5 switch, fallthrough:** EP `MissingCasesInEnumSwitch`, `FallThrough`; detekt `ElseCaseInsteadOfExhaustiveWhen`
- **§6 time, locale, text:** EP `JavaTimeDefaultTimeZone`, `MisusedWeekYear`, `StringCaseLocaleUsage`; detekt `ImplicitDefaultLocale`
- **§7 breakpoints:** no rule: the script's group and reading

- `./gradlew spotbugsMain`
- detekt without type resolution skips most of its bug rules.
