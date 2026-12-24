# Which image, per stack

From the repo's own pin, never a guess.

| Stack | Pin → image | Install-class steps | Notes |
|---|---|---|---|
| Node / TS | `.nvmrc`, `engines.node`, `volta` → `node:<v>-bookworm-slim`; `packageManager` via corepack | `pnpm install`, `npm ci`, `yarn install`, `bun install` | `corepack enable` needs the registry under `NETWORK=1`; `--frozen-lockfile` is the doc's choice, not the runner's |
| Python | `.python-version`, `requires-python` → `python:<x.y>-slim` | `pip install`, `uv sync`, `poetry install`, `pdm install` | a step using `uv` or `poetry` with neither listed as a prerequisite is class 1 |
| Go | `go.mod` `go` line → `golang:<x.y>` | `go mod download` | `GOFLAGS=-mod=mod` only if the doc says so |
| Rust | `rust-toolchain(.toml)` → `rust:<v>` | `cargo fetch`, `cargo build` | caches stay in the container |
| JVM / .NET / PHP / Ruby | `.java-version`, `global.json`, `composer.json` `php`, `.ruby-version` → the official image | `./gradlew build`, `dotnet restore`, `composer install`, `bundle install` | a Gradle wrapper download needs `NETWORK=1` |
| devcontainer | `.devcontainer/devcontainer.json` `image` | as the stack | a devcontainer with `build:` or features is `checked · partial`: the lane uses its base image |
| Nix | `flake.nix` / `shell.nix` | `nix develop` | `checked · partial` [K?]: needs a Nix image and the network |
