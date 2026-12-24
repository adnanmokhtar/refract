# What runs a sample, per stack

Always in a scratch copy (`git archive HEAD | tar -x -C "$OUT/copy"`), caches sent to `$OUT`, installed binaries only, telemetry off. Never Runme: it runs any shell a doc holds.

| Stack | 1 compile / import | 2 doctest | 3 embeds | 4 harness configured | Trap |
|---|---|---|---|---|---|
| **TS / JS** | `tsc --noEmit --incremental false` on a scratch `tsconfig` that `extends` the package's own; typescript-docs-verifier or twoslash when the repo uses them | none | embedme `--verify`, `file=` (remark-code-import), `!!raw-loader` | a `typescript-docs-verifier` script, twoslash in the site | `@eslint/markdown` turns off `no-undef`; `eslint-plugin-jsdoc` `check-examples` is dead on ESLint ≥ 8; build the package first for self-imports |
| **Python** | `ast.parse` for every candidate, then the import in the project venv | `pytest --doctest-glob='*.md' --doctest-modules -p no:cacheprovider`; pytest-examples; Sybil; pytest-markdown-docs | `literalinclude` (Sphinx), `--8<--` (pymdownx.snippets) | `[tool.pytest.ini_options] addopts` with `--doctest-glob`, a `pytest-examples` test, a Sybil `conftest.py` | doctest-glob runs only `>>>` prompts; exit **5** = nothing collected (NOT-RUN); Sybil skips unknown fence languages |
| **Rust** | `cargo test --doc --offline` (`mdbook test` for a book) | the same | none | `doctest = false` in `[lib]` silences it | `ignore` / `no_run` / `compile_fail` are intentional; rustdoc lints are warnings |
| **Go** | `go vet ./...` | `go test -run Example ./...` (`// Output:` checked) | none | `Example` functions exist | no `// Output:` means compile only |
| **JVM / Kotlin** | `javac` against the build classpath only when Gradle or Maven resolves offline [K?] | kotlinx-knit `knitCheck` (incubator) [K?] | `{@snippet}` (JEP 413: javadoc does not compile snippets) | none | partial lane |
| **Elixir** | `mix compile` | `doctest_file "README.md"` under `mix test` | none | `doctest` in a test module | opaque `#Name<…>` output is a comment |
| **OpenAPI** (5) | none | none | none | none | engine `specex` (JSON); `REDOCLY_TELEMETRY=off redocly lint` (`no-invalid-media-type-examples`, `no-invalid-schema-examples`); Spectral with an explicit ruleset (`oas3-valid-media-example`, `oas3-valid-schema-example`); no ruleset lints nothing |

Rust, Go and Elixir lanes run the project's own command in `$OUT/copy` with caches redirected (`CARGO_TARGET_DIR="$OUT/target" cargo test --doc --offline`; `GOCACHE="$OUT/gocache" GOFLAGS=-mod=readonly go test -run Example ./...`; `MIX_BUILD_PATH="$OUT/_build" mix test`) when the toolchain at the pinned version is on the PATH; else `NOT-RUN (toolchain)`.
