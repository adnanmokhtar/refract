# Tools that find unused and unreachable code: Java and Kotlin

Read the installed version and the enabled rules first; these were checked in October 2026. Run installed tools only. An absent one is `NOT-RUN (<tool> not installed; to enable: <install command>)`, one that errors is `blocked`.

- **§1 unused files / exports (whole program):** PMD `UnusedPrivateMethod` / `UnusedPrivateField`; detekt `UnusedPrivateMember` / `UnusedPrivateClass`. No mature whole-program OSS tool: public members stay Investigate
- **§3 unreachable / constant condition:** `javac` rejects unreachable statements; detekt `UnreachableCode`
- **Traps:** Spring beans, JPA no-arg constructors and Jackson setters are reached by reflection (§ 65)
