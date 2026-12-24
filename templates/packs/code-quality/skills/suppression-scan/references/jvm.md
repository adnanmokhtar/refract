# How this stack suppresses, and how to see behind it: Java and Kotlin

Read the installed version and the enabled rules first; these were checked in October 2026: Error Prone 2.50, SpotBugs 4.10.4, detekt 1.23. Run installed tools only. An absent one is `NOT-RUN (<tool> not installed; to enable: <install command>)`, one that errors is `blocked`.

- **Inline forms:** `@SuppressWarnings("…")`, Kotlin `@Suppress("…")`, `// NOSONAR`
- **Unsuppressed re-run (the proof):** the annotation deleted in a scratch copy; Error Prone `-Xep:<Name>:ERROR`
- **Unused / reason checks:** none built in (Java, detekt)
- **Config that silences (§3):** Error Prone check levels, SpotBugs `excludeFilter`, a detekt baseline or `active: false`
