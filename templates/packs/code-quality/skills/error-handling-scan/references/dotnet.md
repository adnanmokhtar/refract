# Rules and commands that find hidden errors: C# and .NET

Read the installed version and the enabled rules first; these were checked in October 2026: Roslyn, VS Threading 18.7. Run installed tools only. An absent one is `NOT-RUN (<tool> not installed; to enable: <install command>)`, one that errors is `blocked`.

- **§1 to §3 swallow, success-shaped value, ignored result:** CA1031, CA1806
- **§4 async:** CS4014, VSTHRD100, VSTHRD110, CA2012
- **§5 to §6 catch-all, cause, finally:** CA2200 (`throw ex;`)
- **§7 paired state:** CA2000
- **Runtime hook (proof):** `TaskScheduler.UnobservedTaskException`

- `dotnet build -warnaserror`
