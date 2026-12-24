# flake-source-scan: Rust

## Rust

- **Freeze clock / zone:** an injected clock; tokio `start_paused`
- **Seed and order:** `--shuffle` is nightly-only; `cargo nextest` (a process per test) vs `cargo test`
- **Repeat:** a nextest loop with `--retries 0`
