# Tools that find unused and unreachable code: PHP

Read the installed version and the enabled rules first; these were checked in October 2026. Run installed tools only. An absent one is `NOT-RUN (<tool> not installed; to enable: <install command>)`, one that errors is `blocked`.

- **§1 unused files / exports (whole program):** shipmonk/dead-code-detector 1.4.2 (a PHPStan extension; it finds dead cycles too)
- **§3 unreachable / constant condition:** PHPStan `deadCode.unreachable`
- **Traps:** Laravel facades and container bindings by string
