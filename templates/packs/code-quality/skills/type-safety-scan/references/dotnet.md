# Checker rules and commands that find type escapes: C# and .NET

Read the installed version and the enabled rules first; these were checked in October 2026: Roslyn. Run installed tools only. An absent one is `NOT-RUN (<tool> not installed; to enable: <install command>)`, one that errors is `blocked`.

- **§1 unchecked cast:** by reading
- **§2 non-null assertion:** nullable warnings CS8600 to CS8625 as errors
- **§3 strictness:** `<Nullable>enable</Nullable>` + `<WarningsAsErrors>nullable</WarningsAsErrors>`
- **§4 escape type on the surface:** `dynamic` by reading
- **Ratchet:** no rule: the script's group and reading

- `dotnet build -warnaserror`
