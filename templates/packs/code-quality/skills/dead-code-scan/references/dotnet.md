# Tools that find unused and unreachable code: C# and .NET

Read the installed version and the enabled rules first; these were checked in October 2026. Run installed tools only. An absent one is `NOT-RUN (<tool> not installed; to enable: <install command>)`, one that errors is `blocked`.

- **§1 unused files / exports (whole program):** IDE0051 (unused private member), IDE0052 (unread private member), IDE0060 (unused parameter)
- **§3 unreachable / constant condition:** compiler unreachable-code warning as error
- **Traps:** DI registration by assembly scan
