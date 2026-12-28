# suppression-scan: C#, .NET

Checked in October 2026: Roslyn.

- **Forms:** `#pragma warning disable <ids>`, `[SuppressMessage(…)]`
- **Re-run (the proof):** the pragma deleted in a scratch copy; `dotnet build -warnaserror`
- **Unused or unexplained:** IDE0079 (unnecessary suppression)
- **§3:** `<NoWarn>`, `.editorconfig` `dotnet_diagnostic.<id>.severity = none`
