# Checker rules and commands that find type escapes: Rust

Read the installed version and the enabled rules first; these were checked in October 2026: clippy. Run installed tools only. An absent one is `NOT-RUN (<tool> not installed; to enable: <install command>)`, one that errors is `blocked`.

- **§1 unchecked cast:** `.unwrap()` / `.expect()` on parsed input
- **§2 non-null assertion:** clippy `unwrap_used`, `expect_used` (restriction, opt-in)
- **§3 strictness:** no rule: the script's group and reading
- **§4 escape type on the surface:** no rule: the script's group and reading
- **Ratchet:** cargo-geiger for `unsafe`
