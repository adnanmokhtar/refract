# suppression-scan: Rust

Checked in October 2026: clippy.

- **Forms:** `#[allow(lint)]`, `#![allow(…)]`, `#[expect(lint, reason = "…")]` (Rust ≥ 1.81)
- **Re-run (the proof):** the attribute deleted in a scratch copy; `cargo clippy`
- **Unused or unexplained:** `allow_attributes_without_reason`, `allow_attributes`; an unfulfilled `#[expect]` warns
- **§3:** `[lints]` in `Cargo.toml`, `clippy.toml`
