# Doc-comment tools, per stack

In a scratch copy, installed binaries only. An absent tool is `NOT-RUN`, never a pass. A census row the tool contradicts loses.

| Stack | 1 coverage (ratchet) | 2 contradicts the signature | 3 xref | Trap |
|---|---|---|---|---|
| **Python** | `interrogate -v --fail-under <baseline> <pkg>`; `ruff check --select D1` | pydoclint 0.11 `--style=<the configured one>` (DOC101/102/103/201/501); ruff `D417` (google style only); ruff `DOC` only with `--preview` | Sphinx `-n` (nitpicky) | darglint is archived (2022): never a lane; the pydoclint baseline file regenerates itself, so read it, never trust its count |
| **TS / JS** | TypeDoc `--validation.notDocumented --treatValidationWarningsAsErrors`; API Extractor `ae-undocumented` (`api-extractor run`, never `--local` in a gate) | `eslint-plugin-jsdoc` `check-param-names`, `require-param`, `no-undefined-types` (only when the repo configures the plugin) | TypeDoc `validation.invalidLink` | `notDocumented` is off by default and warnings exit 0; `@internal` and `excludeInternal` change the surface |
| **Rust** | `RUSTFLAGS="-W missing_docs"` (`missing_docs` is a rustc lint) | none: read | `RUSTDOCFLAGS="-D rustdoc::broken_intra_doc_links" cargo doc --no-deps` | lints are warnings unless denied; `CARGO_TARGET_DIR="$OUT/target"` |
| **Go** | `revive` rule `exported` with `-set_exit_status` | none: read | none | revive exits 0 without `-set_exit_status` |
| **JVM** | `javadoc -Xdoclint:missing` | `-Xdoclint:params` | `{@link}` errors under `-Xdoclint:reference` | a build passing `-Xdoclint:none` is silencing it: grep for it (P2) |
| **Dart** | `public_member_api_docs` | none | `dart doc --dry-run` warnings [K?] | `dart analyze` exits 0 on infos without `--fatal-infos` |
