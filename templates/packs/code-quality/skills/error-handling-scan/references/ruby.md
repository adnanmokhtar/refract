# Rules and commands that find hidden errors: Ruby

Read the installed version and the enabled rules first; these were checked in October 2026: RuboCop 1.91. Run installed tools only. An absent one is `NOT-RUN (<tool> not installed; to enable: <install command>)`, one that errors is `blocked`.

- **§1 to §3 swallow, success-shaped value, ignored result:** `Lint/SuppressedException`, `Lint/UselessRescue`
- **§4 async:** no rule: the script's group and reading
- **§5 to §6 catch-all, cause, finally:** `Lint/RescueException`, `Style/RescueStandardError`, `Lint/EnsureReturn`
- **§7 paired state:** block forms, by reading
- **Runtime hook (proof):** no rule: the script's group and reading
