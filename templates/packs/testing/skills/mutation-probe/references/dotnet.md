# mutation-probe: .NET

## .NET

- **Tool:** Stryker.NET 5.0.0
- **Diff-scoped run:** `dotnet stryker --since:<committish> -r json -r html`
- **Survivor in the report:** the JSON report under `StrykerOutput/` → `Survived`
- **Trap:** `--since` is file-granular, default target `master`; `-m "File.cs{10..100}"` is a **character** span, not lines
