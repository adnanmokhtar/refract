# suppression-scan: Java, Kotlin

Checked in October 2026: Error Prone 2.50, SpotBugs 4.10.4, detekt 1.23.

- **Forms:** `@SuppressWarnings("…")`, Kotlin `@Suppress("…")`, `// NOSONAR`
- **Re-run (the proof):** the annotation deleted in a scratch copy; Error Prone `-Xep:<Name>:ERROR`
- **Unused or unexplained:** none built in (Java, detekt)
- **§3:** Error Prone check levels, SpotBugs `excludeFilter`, a detekt baseline or `active: false`
