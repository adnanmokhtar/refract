# coverage-gap: Java and Kotlin

## JVM

- **Producer: every source file, branches on:** JaCoCo `prepare-agent` + `report` (`target/site/jacoco/jacoco.xml`); Kover `koverXmlReport`
- **Report:** JaCoCo XML
- **Trap:** `@Generated` on hand-written code is filtered
