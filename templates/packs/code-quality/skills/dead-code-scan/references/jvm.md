# dead-code-scan: Java, Kotlin

Checked in October 2026.

- **§1:** PMD `UnusedPrivateMethod` / `UnusedPrivateField`; detekt `UnusedPrivateMember` / `UnusedPrivateClass`. No mature whole-program OSS tool: public members stay Investigate
- **§3:** `javac` rejects unreachable statements; detekt `UnreachableCode`
- **Traps:** Spring beans, JPA no-arg constructors and Jackson setters are reached by reflection (§ 65)
