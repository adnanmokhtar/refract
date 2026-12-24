# Java / Kotlin / .NET: JPA, Spring, EF Core

- **Declaration:** `enum XStatus { A, B }`
- **Declared edges:** Spring Statemachine `.source(S.A).target(S.B)`; stateless `.Configure(S.A).Permit(t, S.B)`
- **Writes the script reads:** `setStatus(S.B)`, `x.Status = S.B`
