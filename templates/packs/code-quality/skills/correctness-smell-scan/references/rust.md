# correctness-smell-scan: Rust

Checked in October 2026: clippy.

- **§1:** rustc `unused_must_use`
- **§2:** `eq_op`, `float_cmp`, `nonminimal_bool`
- **§3:** `await_holding_lock`
- **§4:** `cast_possible_truncation`, `cast_sign_loss`
- **§5:** `wildcard_enum_match_arm`
- **§6:** `string_slice`
- **§7:** `dbg_macro`
- `cargo clippy --all-targets -- -D warnings`
