# flake-source-scan: Java and Kotlin (JUnit 6.1, Surefire 3.6)

- Clock and zone: `Clock.fixed(…)`; `-Duser.timezone=…`.
- Order: `MethodOrderer$Random` + `junit.jupiter.execution.order.random.seed`; `-Dsurefire.runOrder=random`. Hash-order assumptions: NonDex 2.2.5.
- Repeat: `@RepeatedTest(N)`.
