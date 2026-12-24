# Java / Kotlin: JPA/Hibernate

- **Immutability / balance controls (safe):** Hibernate `@Immutable` on the entry entity
- **Mutation shapes (§2 candidates):** `@Modifying @Query("update Entry …")`, `repo.delete`
- **Idempotent posting (§3):** `@Table(uniqueConstraints = …)`
