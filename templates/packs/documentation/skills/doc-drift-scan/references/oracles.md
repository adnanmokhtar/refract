# Where each stack keeps what a doc claims

The number is the class in SKILL.md. Only the places easily missed; a cell marked partial or [K?] was not measured: say `partial`, never plain clean.

| Stack | Scripts (3) | Flags (4) | Env (8 to 10) | Endpoints (11) | Pins (6, 7) |
|---|---|---|---|---|---|
| **Node / TS** | scripts in every workspace, dependency bins, `turbo.json` tasks | the script file a doc runs and its one-hop imports; `bin` entries | `import.meta.env`, zod / envalid / t3-env / Joi schemas, `configService.get` | `setGlobalPrefix`, `@Controller` | `packageManager`, `volta`, Dockerfile, CI `node-version` |
| **Python** | `[tool.poe.tasks]`, `[project.scripts]`, tox envs | argparse / click / typer names in the script and imports | pydantic-settings (`env_prefix`) | `APIRouter(prefix=)` | `.python-version`, `requires-python`, `.tool-versions` |
| **Go** | Makefile, Taskfile | `go run ./cmd/x` sources (cobra, `flag`) | envconfig tags | `HandleFunc`, gin / chi / echo routes | `go.mod` `go` line |
| **Rust** | Makefile, justfile | `cargo run` sources (clap) | `env::var` | partial | `rust-toolchain(.toml)` |
| **JVM / .NET** | Gradle tasks [K?] | picocli / System.CommandLine sources | `@Value("${x:d}")` | class `@RequestMapping` + method | `pom.xml`, `.java-version`, Dockerfile |
| **PHP / Ruby** | `composer.json` scripts, Rakefile [K?] | artisan sources [K?] | `env('X')`, `ENV.fetch` | `Route::get` | `composer.json` `php`, `.ruby-version` |
| **Deploy** | none | none | compose, k8s, Helm values, CI env | none | compose / k8s `image:` tags |

Claims are read from inline code spans and shell fences; front matter and HTML comments are skipped. reStructuredText (Sphinx) is partial: anchors print CHECK.
