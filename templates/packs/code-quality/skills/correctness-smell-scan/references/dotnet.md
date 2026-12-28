# correctness-smell-scan: C#, .NET

Checked in October 2026: Roslyn, VS Threading 18.7. A class not listed has no rule here: read.

- **§1:** CA1806
- **§2:** CA2013, CA2242
- **§4:** `<CheckForOverflowUnderflow>`
- **§5:** CS8509
- **§6:** CA1304, CA1305, CA1309, CA1311
- `dotnet build -warnaserror`
