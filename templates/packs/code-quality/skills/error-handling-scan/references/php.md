# Rules and commands that find hidden errors: PHP

Read the installed version and the enabled rules first; these were checked in October 2026: PHPStan 2.2. Run installed tools only. An absent one is `NOT-RUN (<tool> not installed; to enable: <install command>)`, one that errors is `blocked`.

- **§1 to §3 swallow, success-shaped value, ignored result:** `catch.neverThrown`; greps
- **§4 async:** no rule: the script's group and reading
- **§5 to §6 catch-all, cause, finally:** grep 6a (`getMessage()` only)
- **§7 paired state:** no rule: the script's group and reading
- **Runtime hook (proof):** no rule: the script's group and reading
