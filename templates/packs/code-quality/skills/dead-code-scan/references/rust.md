# dead-code-scan: Rust

Checked in October 2026.

- **§1:** rustc `dead_code` (crate-private items only; `pub` in a library is never flagged)
- **§3:** rustc `unreachable_code`
- **Traps:** cargo-machete 0.9.2 / cargo-udeps 0.1.61 are dependency tools → §2
