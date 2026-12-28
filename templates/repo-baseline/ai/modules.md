# Modules

One row per module or feature area, filled at `/setup-project` from `.claude/_extracted-codebase.md § Modules`. Every new file has a home here BEFORE it is written (hard rule A16).

Last updated: <YYYY-MM-DD>

## Module catalog

| Module | Path | Owns | Public surface | Cross-cuts |
|---|---|---|---|---|
| <name> | `<src/path/>` | <one-line responsibility> | <exported types / endpoints / events> | <auth, i18n, multi-tenant, logging, …> |

- **Path**: the real one, **from the repository root** (`apps/api/src/modules/orders/`, not `modules/orders/`). `.claude/hooks/module-boundaries.sh` maps each written file to a module through this column; a path it cannot find maps nothing, and no boundary fires.
- **Public surface**: what callers may depend on.

**One section per app in a monorepo**: rows may be relative to the app's source root only when the heading carries that root in backticks, ``## apps/api (`apps/api/src/`)``. Under a heading that names no root, a relative row maps to nothing. A boundary line under a rooted heading binds that section's modules only; one under `## Module boundaries` binds every module of that name. A name two sections share is looked up in the importing file's own section first; still ambiguous, it blocks nothing.

## Module boundaries` binds every module of that name. A name two sections share (`orders` in the API and in the web app) is looked up in the importing file's own section first, and a name that stays ambiguous blocks nothing.

## Module boundaries (which modules MUST NOT import which)

**These two lines are executable.** The hook parses this section on every Edit / Write / MultiEdit and refuses an import that crosses a boundary below. Keep the shape exactly, backticks included, with module names from the catalog.

- `<module-A>` MUST NOT import from `<module-B>` — reason: <one line>
- `<module-A>` MAY import from `<module-B>` only via `<facade-or-port>`

`MAY … only via` refuses every route into `<module-B>` **except** the named facade.

What the hook does not see:

- A crossing already in the file: it reads the incoming edit only.
- Any language but TypeScript / JavaScript and Python.
- An alias set only in webpack or vite config. It does resolve relative paths, `tsconfig` / `jsconfig` `paths` (nearest file, `extends` followed), workspace packages and simple `jest.moduleNameMapper` entries; what it cannot resolve it lets through.

No declared boundaries: leave the list empty, which disables the hook; never invent one. A boundary that is wrong is changed here, in its own commit, with its reason. `.claude/.no-module-boundaries` turns the hook off until you delete that file.

## "Where does new code go?" — quick lookup

| New thing | Goes under |
|---|---|
| HTTP endpoint for `<feature-X>` | the module that owns `<feature-X>`'s primary entity (Owns column) |
| Background job for `<feature-X>` | same module, `jobs/` (or project's job convention) |
| Cross-feature shared utility | `shared/` ONLY when ≥2 modules already need it; ≥3 callers means promote to its own module |
| New entity / aggregate root | new module — open an ADR before adding |
| One-off script | `scripts/` (or project's script convention) — not a module |

## Upkeep

A module added, widened or deleted changes its row in the same commit. A deliberate new module links its ADR; a deleted one gets a line in `ai/dynamic/changelog.md`.
