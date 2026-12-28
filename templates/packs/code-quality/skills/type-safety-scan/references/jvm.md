# type-safety-scan: Java, Kotlin

Checked in October 2026: javac, Error Prone 2.50 + NullAway 0.14.2, detekt 1.23. A class not listed has no rule here: read.

- **§1:** `-Xlint:unchecked,rawtypes -Werror`; detekt `UnsafeCast`
- **§2:** NullAway; detekt `UnsafeCallOnNullableType`
- **§3:** NullAway's annotated packages
- **§4:** raw types via `-Xlint:rawtypes`
