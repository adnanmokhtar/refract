# type-safety-scan: C#, .NET

Checked in October 2026: Roslyn. A class not listed has no rule here: read.

- **§2:** nullable warnings CS8600 to CS8625 as errors
- **§3:** `<Nullable>enable</Nullable>` + `<WarningsAsErrors>nullable</WarningsAsErrors>`
- **§4:** `dynamic` by reading
- `dotnet build -warnaserror`
