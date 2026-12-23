---
name: module-scaffold
description: "Use when /add-module, or a person, needs the files of a new backend module: entity, repository, use cases, DTOs, routes, wiring, migration and tests, copied in shape from one named module of the project."
kind: skill
pack: backend
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# module-scaffold

Writes the files of a new module in the shape of one that exists. No sibling named by path: stop; a layout from an architecture document alone is a guess.

## Steps

1. **Take from the caller**: the name, one line of purpose, and the operations `/add-module` step 3 admitted. Never assume all five.
2. **Take from the sibling**, without asking: folders and file names, import order, wiring style and tokens, exports, validation library, error type, tenant and soft-delete base classes, translations, test names. Read every file. Check the layout in `ai/patterns/project-structure.md` and `.claude/references/<framework>.md`.
3. **Write each file the sibling has, for the operations admitted**: the entity, its errors, the repository interface and its implementation, the mapper, one use case for each operation, the routes, request and response DTOs, wiring, translations.
4. **Write the migration**, up and down, with an index on each foreign key and the tenant key, and a unique constraint on each natural key.
5. **Write the tests the sibling has**: use case, repository on the real engine, routes end to end, and one that starts the module.
6. **Register it**: the app's root module, `ai/modules.md`, `ai/status.md`.
7. Run lint, typecheck, the migration up and down, and the tests.

## Each file must hold

- A rule on every request field, in the sibling's library. The response is a DTO, never the entity.
- The tenant in every query, and deleted rows left out, where the project does so.
- A list with a maximum and an order that ends in the id. A create that answers 201 with a `Location`. An unknown id that answers 404.
- Mappers that survive a missing relation.
- No `TODO`, no empty `down`, no test without a real assertion. Business rules beyond these operations are not invented: list them as next steps.

## Output

```
Module scaffold: <name>   mirrors <path>
Files: <n> written, <n> changed   Operations: <list>
Migration: <path>  up, down <ran | not run>   Lint, types, tests: <result of each>
Next: <business rules still to write>
```

A red check means not done. A file that differs from the sibling's shape is redone.
