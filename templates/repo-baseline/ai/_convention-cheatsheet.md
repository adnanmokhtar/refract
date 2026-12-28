# Convention cheat sheet

The top ~20 rules of `ai/conventions.md`, for code edits. **Derived: a new rule is written there, never here**; `/refresh-knowledge` regenerates this file (a rule found here is folded into `ai/conventions.md` first, `@knowledge-curator` § 8).

> **All values below are placeholders**, filled at setup from this codebase's extraction. Never copy a class, library or rule from another project. Leave out what this codebase does not use.

Last updated: <YYYY-MM-DD by knowledge-curator>

---

## File naming

1. Source files: <detected case + extension>
2. Test files: <detected pattern + colocation>
3. Migrations: <detected pattern, or n/a if no DB>

## Class / identifier naming

4. Classes: <detected case>
5. Properties / functions: <detected case>
6. DB columns: <detected case, or n/a>
7. Constants: <detected case>
8. DI tokens: <detected style — Symbol / string constants / framework-native / none>

## Suffix matrix (only fill rows the codebase actually uses)

| Concept | Suffix in this codebase |
|---|---|
| <e.g., Service / Handler / UseCase — this codebase's word> | <detected suffix> |
| <e.g., Controller / Router / View / Endpoint> | <detected suffix> |
| <e.g., Repository / DAO / Query / Mapper> | <detected suffix> |
| <e.g., DTO / Schema / Form / Serializer> | <detected suffix + create/update prefix if any> |
| <e.g., Entity / Model / Record> | <detected suffix> |

## Base classes / inheritance patterns (only if the project uses inheritance bases)

9. `<DetectedBase>` at `<detected/path>` — <N> extenders
10. `<DetectedBase>` at `<detected/path>` — <N> extenders

## MUST (top invariants — derived from this project's extraction + always-on rules)

11. <MUST rule 1 — derived from extraction>
12. <MUST rule 2>
13. <MUST rule 3>
14. <MUST rule 4>
15. <MUST rule 5>

## MUST NOT (top anti-patterns — from this project's extraction + always-on)

16. No `<broad-type from extraction — e.g. any / interface{} / dict>`
17. No `<noisy-debug primitive from extraction — e.g. console.log / print>` — use `<detected logger>`
18. <MUST NOT rule 3>
19. <MUST NOT rule 4>

## Code style (from manifest + formatter config)

- Quotes: <detected> · Indent: <detected> · Line width: <detected> · Semicolons, line endings: <detected>
