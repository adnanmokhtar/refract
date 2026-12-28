# Java / Kotlin: writes that slip past a guard in the code

- Hibernate `@Immutable`: a changed entity is dropped with no error, and a bulk `update Entry …` query still runs with only a warning by default (5.2 to 6).
- `@Modifying` queries skip entity listeners.
