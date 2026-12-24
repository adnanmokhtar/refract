# Tools that find unused and unreachable code: Rust

Read the installed version and the enabled rules first; these were checked in October 2026. Run installed tools only. An absent one is `NOT-RUN (<tool> not installed; to enable: <install command>)`, one that errors is `blocked`.

- **§1 unused files / exports (whole program):** rustc `dead_code` (crate-private items only; `pub` in a library is never flagged)
- **§3 unreachable / constant condition:** rustc `unreachable_code`
- **Traps:** cargo-machete 0.9.2 / cargo-udeps 0.1.61 are dependency tools → §2
