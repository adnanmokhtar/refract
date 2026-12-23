# Java / Kotlin: Spring, JPA/Hibernate, Moneta

- **Money type and default rounding:** `BigDecimal`; `setScale(n)` with one argument throws when rounding is needed; Moneta `Monetary.getDefaultRounding()`
- **Proration / anchor primitive (safe):** `java.time` `plusMonths` clamps
- **Snapshot shape (safe):** `@Embedded` money on the line
