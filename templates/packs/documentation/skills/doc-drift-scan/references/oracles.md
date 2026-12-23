# Where each stack keeps what a doc claims

The number is the class in SKILL.md. A cell marked partial or [K?] was not measured: say `partial`, never plain clean.

| Stack | Scripts (3) | Flags (4) | Env (8 to 10) | Endpoints (11) | Pins (6, 7) |
|---|---|---|---|---|---|
| **Node / TS** | `package.json` scripts in every workspace, dependency bins, `turbo.json` tasks; pnpm / npm / yarn / bun forms, `--filter`, `-C`, `cd` | the script file a doc runs (`node`, `tsx`, `./x.sh`) and its one-hop imports; `bin` entries | `process.env`, `import.meta.env`, zod / envalid / t3-env / Joi schemas, `configService.get` | Nest `@Controller` + `@Get`, Express / Fastify `router.get`, `setGlobalPrefix` | `.nvmrc`, `engines`, `packageManager`, `volta`, Dockerfile, CI `node-version` |
| **Python** | `[tool.poe.tasks]`, `[project.scripts]`, tox envs | argparse / click / typer names in the script and imports | `os.getenv`, `os.environ`, pydantic-settings (`env_prefix`) | FastAPI `@router.get` + `APIRouter(prefix=)`, Flask `@app.route` | `.python-version`, `requires-python`, `.tool-versions` |
| **Go** | Makefile, Taskfile | `go run ./cmd/x` package sources (cobra, `flag`) | `os.Getenv`, `os.LookupEnv`, envconfig tags | `HandleFunc`, gin / chi / echo routes | `go.mod` `go` line |
| **Rust** | Makefile, justfile | `cargo run` package sources (clap) | `env::var` | partial | `rust-toolchain(.toml)` |
| **JVM / .NET** | Gradle tasks [K?], Makefile | picocli / System.CommandLine sources | `System.getenv`, `@Value("${x:d}")`, `GetEnvironmentVariable` | Spring `@RequestMapping` + `@GetMapping` | `pom.xml`, `.java-version`, Dockerfile |
| **PHP / Ruby** | `composer.json` scripts, Rakefile [K?] | artisan sources [K?] | `env('X')`, `getenv`, `ENV.fetch` | `Route::get` | `composer.json` `php`, `.ruby-version` |
| **Deploy** | none | none | compose, k8s, Helm values, CI env | none | compose / k8s `image:` tags |

Read each tool's version from the lockfile before trusting a default.

| Surface | Read as | Notes |
|---|---|---|
| Markdown / MDX (GitHub, MkDocs, Docusaurus, VitePress, mdBook, Hugo) | fence-aware, front matter and HTML comments skipped; inline code spans and shell fences carry the claims | the renderer is detected from `mkdocs.yml`, `docusaurus.config.*`, `book.toml`, `.vitepress/config.*`, `hugo.*` |
| reStructuredText (Sphinx) | `code-block` and `::` blocks, ``literal`` spans, `` `t <target>`_ `` links | partial: anchors print CHECK |
