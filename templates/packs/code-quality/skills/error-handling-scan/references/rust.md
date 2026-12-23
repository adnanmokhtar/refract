# Rules and commands that find hidden errors: Rust

Read the installed version and the enabled rules first; these were checked in October 2026: clippy. Run installed tools only. An absent one is `NOT-RUN (<tool> not installed; to enable: <install command>)`, one that errors is `blocked`.

- **§1 to §3 swallow, success-shaped value, ignored result:** `let_underscore_must_use`, `unused_result_ok`, `map_err_ignore`
- **§4 async:** `let_underscore_future`
- **§5 to §6 catch-all, cause, finally:** no rule: the script's group and reading
- **§7 paired state:** `await_holding_lock`
- **Runtime hook (proof):** no rule: the script's group and reading
