# test-double-scan: .NET

## .NET

- **Checked double:** Moq `MockBehavior.Strict`
- **Unchecked shape:** `MockBehavior.Loose`; Moq's default
- **Real engine / real dependency:** Testcontainers .NET 4.15.0 (EF `UseInMemoryDatabase` is not a relational engine)
