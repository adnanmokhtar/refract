# suite-execution-scan: Java and Kotlin

- List: the Surefire and Failsafe reports; `*IT` runs only under Failsafe.
- Mask: `-DskipTests`, `testFailureIgnore`, `ignoreFailures`.
- Retry and its gate: Surefire `rerunFailingTestsCount` + `failOnFlakeCount` (default 0 = unlimited); Gradle test-retry + `failOnPassedAfterRetry` (default false).
