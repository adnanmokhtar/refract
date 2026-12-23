# How this stack suppresses, and how to see behind it: Rust

Read the installed version and the enabled rules first; these were checked in October 2026: clippy. Run installed tools only. An absent one is `NOT-RUN (<tool> not installed; to enable: <install command>)`, one that errors is `blocked`.

- **Inline forms:** `#[allow(lint)]`, `#![allow(…)]`, `#[expect(lint, reason = "…")]` (Rust ≥ 1.81)
- **Unsuppressed re-run (the proof):** the attribute deleted in a scratch copy; `cargo clippy`
- **Unused / reason checks:** `allow_attributes_without_reason`, `allow_attributes`; an unfulfilled `#[expect]` warns
- **Config that silences (§3):** `[lints]` in `Cargo.toml`, `clippy.toml`
