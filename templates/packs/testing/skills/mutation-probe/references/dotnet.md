# mutation-probe: .NET

- Stryker.NET 5.0.0: `dotnet stryker --since:<committish> -r json -r html`; survivors are `Survived` in the JSON under `StrykerOutput/`.
- `--since` works by file and defaults to `master`. `-m "File.cs{10..100}"` is a **character** span, not lines.
