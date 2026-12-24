# How this stack suppresses, and how to see behind it: C# and .NET

Read the installed version and the enabled rules first; these were checked in October 2026: Roslyn. Run installed tools only. An absent one is `NOT-RUN (<tool> not installed; to enable: <install command>)`, one that errors is `blocked`.

- **Inline forms:** `#pragma warning disable <ids>`, `[SuppressMessage(…)]`
- **Unsuppressed re-run (the proof):** the pragma deleted in a scratch copy; `dotnet build -warnaserror`
- **Unused / reason checks:** IDE0079 (unnecessary suppression)
- **Config that silences (§3):** `<NoWarn>`, `.editorconfig` `dotnet_diagnostic.<id>.severity = none`
