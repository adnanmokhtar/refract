# error-handling-scan: C#, .NET

Checked in October 2026: Roslyn, VS Threading 18.7.

- **§1 to §3:** CA1031, CA1806
- **§4:** CS4014, VSTHRD100, VSTHRD110, CA2012
- **§5 to §6:** CA2200 (`throw ex;`)
- **§7:** CA2000
- **Proof at run time:** `TaskScheduler.UnobservedTaskException`
- `dotnet build -warnaserror`
