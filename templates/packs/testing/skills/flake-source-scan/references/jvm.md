# flake-source-scan: Java and Kotlin

## JVM (JUnit 6.1, Surefire 3.6)

- **Freeze clock / zone:** `Clock.fixed(…)`; `-Duser.timezone=…`
- **Seed and order:** `MethodOrderer$Random` + `junit.jupiter.execution.order.random.seed`; `-Dsurefire.runOrder=random`
- **Network guard:** WireMock, MockWebServer
- **Leak / race oracle:** NonDex 2.2.5 for hash-order assumptions
- **Repeat:** `@RepeatedTest(N)`
