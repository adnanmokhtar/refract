# Go / .NET: writes that slip past a guard in the code

- EF Core 7+ `ExecuteUpdate` / `ExecuteDelete` skip the change tracker and `SaveChanges` interceptors.
- GORM `UpdateColumn(s)` skips hooks.
