# Go / .NET

- **Immutability / balance controls (safe):** DB triggers; EF interceptors
- **Mutation shapes (§2 candidates):** GORM `Update`/`Delete`; EF `Update`/`Remove`
- **Idempotent posting (§3):** `uniqueIndex` tags; `HasIndex(...).IsUnique()`
