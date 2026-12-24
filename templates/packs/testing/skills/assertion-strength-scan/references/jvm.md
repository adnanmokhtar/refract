# assertion-strength-scan: Java and Kotlin

## JVM

- **Case declaration · assertion shape:** `@Test` · AssertJ, JUnit, Mockito `verify`
- **Lint lane:** error-prone 2.50: `JUnit4TestNotRun`, `CheckReturnValue`, `MissingFail`, `AssertionFailureIgnored`, `MockitoUsage`, `SelfAssertion`, `TestExceptionChecker`; PMD 7.28: `UnitTestShouldIncludeAssert`, `UnnecessaryBooleanAssertion`, `WrongTestAnnotation`
- **Runtime switch:** Mockito strict stubs
