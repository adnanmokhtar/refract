# Rules and commands that find logic bugs: C# and .NET

Read the installed version and the enabled rules first; these were checked in October 2026: Roslyn, VS Threading 18.7. Run installed tools only. An absent one is `NOT-RUN (<tool> not installed; to enable: <install command>)`, one that errors is `blocked`.

- **§1 discarded result:** CA1806
- **§2 equality, logic, regex:** CA2013, CA2242
- **§3 shared or captured state:** no rule: the script's group and reading
- **§4 numbers, bounds, order:** `<CheckForOverflowUnderflow>`
- **§5 switch, fallthrough:** CS8509
- **§6 time, locale, text:** CA1304, CA1305, CA1309, CA1311
- **§7 breakpoints:** no rule: the script's group and reading

- `dotnet build -warnaserror`
