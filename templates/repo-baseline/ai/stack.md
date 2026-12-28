# Stack

Filled at `/setup-project` from the manifests. **No guessing**: a row still reading `<e.g., …>` had no signal in a manifest; never fill it from memory of similar projects.

Last updated: <YYYY-MM-DD>

## Runtime / Language

- **Language**: <e.g., TypeScript 5.4 / Python 3.12 / Go 1.22 / Rust 1.78>
- **Runtime**: <Node 20 / Bun 1.x / Deno / CPython / PyPy / GraalVM / native>
- **Type system**: <strict / loose / dynamic — from `tsconfig.json` / `mypy.ini` / equivalent>

## Framework(s)

**One Primary per package**, from `.claude/codebase-profile.md § 17`. `monorepo` / `workspace`: fill the table, never demote one package's framework to "auxiliary". `single`: delete the table and fill the two bullets.

| Package | Root | Language + runtime | Primary framework | Auxiliary |
|---|---|---|---|---|
| `<member-a>` | `<path>` | <lang + version> | <framework + version> | <libs> |
| `<member-b>` | `<path>` | <lang + version> | <framework + version> | <libs> |

- **Primary**: <NestJS 11 / Django 5 / Rails 7 / Spring Boot 3 / FastAPI / Nuxt 3 / Next 14 / …>
- **Auxiliary**: <BullMQ for queues / OpenTelemetry for tracing / etc.>

## Package manager

- **Tool**: <bun / pnpm / npm / yarn / uv / pip+poetry / cargo / go / composer / bundler>
- **Lockfile**: `<bun.lockb / pnpm-lock.yaml / package-lock.json / yarn.lock / Cargo.lock / poetry.lock>`
- **Workspaces**: <single / monorepo (workspace tool: pnpm-workspaces / nx / turborepo / lerna / cargo-workspaces / go workspaces)>

## Database(s)

- **Primary**: <PostgreSQL 16 / MySQL 8 / SQLite / MongoDB / Redis-as-DB / DynamoDB / …>
- **Migration tool**: <Prisma migrate / TypeORM migrations / Alembic / Rails migrations / Liquibase / Flyway>
- **ORM / data access**: <Prisma / TypeORM / Sequelize / SQLAlchemy / ActiveRecord / GORM / Eloquent / raw SQL>
- **Read replicas / sharding**: <none / configured at <ADR>>

## Cache / queue / search

- **Cache**: <Redis / Memcached / in-process LRU / none>
- **Queue**: <BullMQ / RabbitMQ / Kafka / SQS / Celery+Redis / sidekiq / none>
- **Search**: <Elasticsearch / Meilisearch / Algolia / Postgres FTS / none>

## Key libraries (load-bearing only)

| Library | Version | Purpose | Cross-cuts |
|---|---|---|---|
| <name> | <semver> | <one line> | <auth / logging / multi-tenant / i18n / …> |

## Scripts (the canonical command set)

From `package.json` `scripts:` / `Makefile` / `pyproject.toml`. `<pm>` is the detected package manager.

| Script | What it does | When run |
|---|---|---|
| `<pm> run dev` | Start dev server (auto-reload) | local development |
| `<pm> run test` | Run unit + integration tests | local + CI |
| `<pm> run test:e2e` | E2E suite (when present) | CI / pre-release |
| `<pm> run lint` | Lint (formatter + linter) | pre-commit + CI |
| `<pm> run typecheck` | Type check (TS / mypy / etc.) | pre-commit + CI |
| `<pm> run build` | Build for production | CI / pre-deploy |

## Env files

- `.env` — local development (gitignored)
- `.env.example` — committed template; every variable documented
- `.env.test` — test runner overrides (gitignored)
- `.env.production` — NEVER committed; lives in deploy secret store

Variables, defaults and what breaks when one is missing: `ai/runtime/dependencies-with-traps.md`.

## Build / deploy artifacts

- **Container**: <Dockerfile / Buildpack / serverless / native binary>
- **Deploy target**: <K8s / ECS / Cloud Run / Vercel / Netlify / Render / bare-metal>
- **Pipeline**: <GitHub Actions / CircleCI / GitLab CI / Jenkins>
- **Pipeline file**: `<.github/workflows/main.yml / .gitlab-ci.yml / Jenkinsfile>`

## Detection signals (what `/setup-project` saw)

Written by Phase 2 detection; it decides which packs and tracks apply.

- **Frontend signal**: <yes — Vue/React/Angular/… | no>
- **Backend signal**: <yes — NestJS/Django/Rails/… | no>
- **Multi-tenant signal**: <yes — tenant-context middleware | yes — row-level | no>
- **Webhook signal**: <yes — `/webhooks/*` routes + signature verifier | no>
- **Payment signal**: <yes — `stripe` / `square` / `adyen` in deps | no>
- **AI signal**: <yes — `openai` / `anthropic` / `langchain` in deps | no>
- **Multi-region signal**: <yes — region-aware DB / CDN / queues | no>
- **Workspace shape**: <single | monorepo | workspace> — still three choices here means shape detection never ran
- **Members**: <N> — <member-a> (<stack>), <member-b> (<stack>)
- **Multi-track**: <yes — ≥2 distinct load-bearing stack tracks; track rules are path-scoped per member | no>

`/setup-project --refresh` overwrites the detected sections and keeps hand-edited **Key libraries** rows.
