# Checker rules and commands that find type escapes: Java and Kotlin

Read the installed version and the enabled rules first; these were checked in October 2026: javac, Error Prone 2.50 + NullAway 0.14.2, detekt 1.23. Run installed tools only. An absent one is `NOT-RUN (<tool> not installed; to enable: <install command>)`, one that errors is `blocked`.

- **§1 unchecked cast:** `-Xlint:unchecked,rawtypes -Werror`; detekt `UnsafeCast`
- **§2 non-null assertion:** NullAway; detekt `UnsafeCallOnNullableType`
- **§3 strictness:** NullAway's annotated packages
- **§4 escape type on the surface:** raw types via `-Xlint:rawtypes`
- **Ratchet:** no rule: the script's group and reading
