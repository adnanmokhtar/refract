# suite-execution-scan: Java and Kotlin

## JVM

- **Collected-list oracle:** Surefire / Failsafe reports; `*IT` runs only under Failsafe
- **Masking switches to look for:** `-DskipTests`, `testFailureIgnore`, `ignoreFailures`
- **Retry and its flaky gate:** Surefire `rerunFailingTestsCount` + `failOnFlakeCount` (default 0 = unlimited); Gradle test-retry + `failOnPassedAfterRetry` (default false)
