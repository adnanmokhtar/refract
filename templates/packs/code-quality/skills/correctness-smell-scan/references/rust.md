# Rules and commands that find logic bugs: Rust

Read the installed version and the enabled rules first; these were checked in October 2026: clippy. Run installed tools only. An absent one is `NOT-RUN (<tool> not installed; to enable: <install command>)`, one that errors is `blocked`.

- **§1 discarded result:** rustc `unused_must_use`
- **§2 equality, logic, regex:** `eq_op`, `float_cmp`, `nonminimal_bool`
- **§3 shared or captured state:** `await_holding_lock`
- **§4 numbers, bounds, order:** `cast_possible_truncation`, `cast_sign_loss`
- **§5 switch, fallthrough:** `wildcard_enum_match_arm`
- **§6 time, locale, text:** `string_slice`
- **§7 breakpoints:** `dbg_macro`

- `cargo clippy --all-targets -- -D warnings`
