# Conventions

The full convention reference; `ai/_convention-cheatsheet.md` is its top 20. Filled at `/setup-project` from `.claude/_extracted-codebase.md § Conventions`, then edited by hand.

> Every `<...>` value comes from THIS codebase's extraction, never from another project's file: the leak scan (Phase 5.3.5) refuses a name the extraction does not hold. A class cited here that the code does not have means the extraction failed: re-run `/setup-project --refresh`.

Last updated: <YYYY-MM-DD>

## Scope — how many answers does each section have?

From `.claude/codebase-profile.md § 17` (`repo_shape` + `members`): `single` → one value per row, and delete the per-package section; `monorepo` / `workspace` → every section that describes code is answered once per member.

> **Never average two packages into one convention.** Members that disagree are two conventions; a blended value is wrong for both and every agent then "corrects" good code toward it. Record one value only after checking every member.

## Per-package conventions

One row per member; an `all packages` row only after checking each. **Delete this section when `repo_shape: single`.**

| Package | Root | Stack | Source file naming | Test file naming | Classes | Functions | Constants | Alias root | Error base | Test framework |
|---|---|---|---|---|---|---|---|---|---|---|
| `<member-a>` | `<path>` | <lang + framework> | <naming> | <naming> | <case> | <case> | <case> | `<alias>` | `<Base>` | <framework> |
| `<member-b>` | `<path>` | <lang + framework> | <naming> | <naming> | <case> | <case> | <case> | `<alias>` | `<Base>` | <framework> |

**This matrix outranks the sections below**: where a member's row differs, the section says `see per-package matrix`. A file belongs to the member with the longest matching `Root`; one outside every root follows the repo-wide sections only.

## File naming

- **Source files**: <e.g., kebab-case.ts / snake_case.py / PascalCase.cs>
- **Test files**: <e.g., `*.spec.ts` colocated / `tests/test_*.py` mirrored>
- **Migrations**: <e.g., `<NNNN>-<slug>.ts` / `<YYYYMMDDHHMMSS>_<slug>.py`>  (OMIT if no DB)
- **Generated files**: <e.g., `*.generated.ts`, never hand-edited>

## Identifier naming

- **Classes**: <PascalCase | snake_case (in Python) | …>
- **Functions / methods**: <camelCase | snake_case | …>
- **Constants**: <SCREAMING_SNAKE_CASE | const camelCase | …>
- **DB columns**: <snake_case | camelCase | …>  (OMIT if no DB)
- **DI tokens**: <Symbol-based | string-constant | framework-native — `@Injectable` / `@Bean` / `@Component` / …>
- **Test helpers**: <`make<Entity>` factories | `<Entity>Factory.build()` | …>

## Folder structure

```
<src/>
├── <layer-1>/         # <responsibility>
├── <layer-2>/         # <responsibility>
├── <layer-3>/         # <responsibility>
└── <shared/>          # <only what's used by ≥2 callers>
```

Boundaries: `ai/modules.md § Module boundaries`.

## Imports

- **Alias scheme**: <e.g., `@/` → `src/`, `@core/` → `src/core/` — derived from `tsconfig.json` / `pyproject.toml` / equivalent>
- **Order**: <node_modules → aliases → relative — from extraction or formatter config>
- **Forbidden**: <wildcard imports, deep imports through internals, cross-module imports without facade>

## Errors

- **Base class hierarchy**: `<DetectedBase>` at `<path>` — extends to <DomainError, InfraError, ValidationError, …>
- **HTTP mapping** (if applicable): <`status_code` per error type>
- **Never throw**: <generic `Error` / `Exception` — must use project hierarchy>
- **Catch policy**: every `catch` must (a) route through `<project-error-handler>` OR (b) include a comment explaining recovery + log at debug level. **No silent catches.**

## Logging

- **Logger**: <name@version — `pino` / `winston` / `loguru` / `slf4j` / `zap`>
- **Levels in use**: <trace / debug / info / warn / error / fatal — actual subset>
- **Structured fields convention**: <camelCase keys / specific field names like `requestId`, `tenantId`, `userId`>
- **NEVER log**: <secrets, full PII, tokens, full request bodies on error paths>
- **NEVER use**: <`console.log` / `print` / `System.out.println` — debug primitives banned>

## Validation

- **Library**: <class-validator / Zod / Pydantic / Joi / Marshmallow>
- **Where**: <controller boundary / service boundary / both>
- **DTO convention**: <`Create<Entity>Dto` / `<Entity>Schema` / `<Entity>Request`>

## Tests

- **Framework**: <vitest / jest / pytest / rspec / junit — from manifest>
- **Location**: <colocated `*.spec.ts` next to source / mirrored `tests/` tree / `__tests__/` per module>
- **Naming**: <pattern from extraction>
- **What's required**: <unit for every service method? E2E for every endpoint? — from extraction or team agreement>
- **Coverage threshold**: <%age — from CI config OR "advisory only">
- **Factories**: <FactoryBot / factory_boy / fishery / hand-rolled — from `test/factories/` if shipped>

## Base classes / inheritance patterns

(OMIT for functional / module-style codebases.)

| Base | Path | Extenders | Purpose | Pattern doc |
|---|---|---|---|---|
| `<BaseName>` | `<path>` | <count> | <one line> | `ai/patterns/<name>.md` |

## Concurrency / async

(OMIT for sync-by-language stacks.)

- **Primitive**: <`Promise.all` / `asyncio.gather` / goroutines + channels / virtual threads>
- **Bounding**: <`pLimit(N)` / `asyncio.Semaphore(N)` / WaitGroups>
- **Default for independent I/O**: <bounded parallel — never sequential `await`>

## API contract conventions

(OMIT with no API surface.)

- **Style**: <REST / GraphQL / RPC / hybrid>
- **Versioning**: <prefix `/v1/` / header `Accept-Version` / never>
- **Response envelope**: <`{ data, error }` / raw / `Result<T, E>`>
- **Pagination**: <cursor / offset / page+size>
- **Auth**: <JWT / session / OAuth / API key — see `ai/decisions/<NNNN>-auth.md`>

### Cross-stack contract verification

Fill when this repo holds BOTH a producer and a consumer of the same API.

- **Producer → consumer pairs**: `<producer-member>` serves `<consumer-member>` at `<base path>`. List every pair.
- **Verification mechanism**: <generated types from the spec / consumer-driven contract test / shared type package imported by both / NONE — hand-written client types>
- **Where it runs**: <CI job name / pre-commit hook / manual — from the pipeline config>

1. **Classify every contract change `additive` or `breaking` before editing either side**, and grep the whole tree for consumers first. Breaking: a response field removed, renamed or retyped, a required input added, an error code changed.
2. **Verify the consumer against the producer's SHIPPED shape, not the spec on paper**: generated types, a real call or a contract test. *A green consumer build alone does not prove the shapes match*: a hand-written client type compiles against a field the server stopped sending.
3. **Producer ships first and backward-compatible.** No change may need both sides to land at once, even inside one repo: deploys are not atomic, and one side can be rolled back.

Mechanism `NONE` is a **known gap, not a passing state**: record it in `ai/status.md` as a risk.

## i18n / localization

(OMIT with one locale.)

- **Library**: <i18next / vue-i18n / Django translations>
- **Locale files**: `<path>` — every key must exist in every locale (parity check)
- **Fallback**: <`en` / `<base-locale>`>
- **Convention**: <bare keys vs full strings; namespace per module / global namespace>

## Multi-tenancy

(OMIT when single-tenant.)

- **Boundary**: <row-level / schema-per-tenant / DB-per-tenant — from `ai/decisions/<NNNN>-multi-tenancy.md`>
- **Tenant resolution**: <middleware-extracts from JWT / subdomain / header>
- **Auto-filter mechanism**: <repository base auto-applies / explicit per-query>
- **Bypass rules**: <when admin queries can cross tenant — must cite the ADR>

## Code style (from the formatter config: run it, never debate it)

- **Quotes**: <single / double>
- **Indent**: <2 spaces / 4 spaces / tabs>
- **Line width**: <80 / 100 / 120>
- **Trailing commas**: <yes / no / multiline-only>
- **Semicolons / line endings**: <as the formatter says>

## How to add a convention

1. A shape seen 3+ times is logged in `ai/dynamic/learned-patterns.md`; whether to formalize it, in `ai/dynamic/decisions-pending.md`.
2. Write the rule here, never in the cheatsheet, which is regenerated. Contradicting an existing rule also takes an ADR at `ai/decisions/<NNNN>-<slug>.md`.
3. Regenerate the cheatsheet and session digest: `/refresh-knowledge` (learning pack).
