---
name: schema-consistency-audit
description: Use when asked whether a schema is consistent, or to unify column names, types, time zones, nullability, audit fields, soft delete, charsets or index names across tables and migrations. Compares each table with the project's own written convention and ranks differences by the harm to data. Dispatched by /polish on data stacks and by /db-audit.
kind: skill
pack: database
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# schema-consistency-audit

The same idea stored two ways in two tables. A difference is a finding only against the convention the project wrote down; this skill never invents one.

## Run it

```bash
bash <this skill's folder>/scripts/schema-consistency-audit.sh <root>
```

Each `== <class> <what>: <count>` line opens a group. Its lines are places to read, with their callers, never findings by themselves. A group of 0 was searched and is empty; `NOT-RUN` was not searched. A long group is cut at 60 lines and names the file with the rest.

**About 40 files or fewer, or no shell:** read every file whole instead, put each class's question below to it, and mark the class `checked (manual)`.

**S1** prints where the convention lives (`ai/schema-conventions.md`, a schema section of `ai/conventions.md`, else the measured `_extracted-idioms.md § Schema conventions`; the person's file wins) and the project kind. **S2** (`scripts/schema-profile.py`) profiles the schema: names, types, zones, nullability, audit fields. Zero tables means it could not read this schema: profile by reading the migrations.

No convention written: under `/polish` return S2's profile for its step 4.5; under `/db-audit` print `blocked (no conventions file)` with the profile. No schema, map or migration readable: stop and say so. An axis marked `split`, or known only from the measured section, renames nothing until a person confirms it.

## The differences

| Subclass | Look for | Closure verb | Strategy |
|---|---|---|---|
| `timezone-drift` | times with a zone beside times without | `unify-timezone` | expand-contract |
| `type-drift` | one name, two types (money as decimal here, cents there; ids as uuid and text) | `unify-type-choice` | expand-contract |
| `charset-drift` | `utf8` beside `utf8mb4`. Postgres: `N/A (engine)` | `unify-charset` | expand-contract, unless the engine converts online |
| `collation-drift` | two collations on columns that are compared or sorted | `unify-collation` | the same |
| `nullable-drift` | one name, nullable here and not there, no reason given | `unify-nullable` | default, fill, then NOT NULL |
| `soft-delete-drift` | a table the convention names, with no `deleted_at` | `add-soft-delete` | expand-contract, with its queries |
| `audit-field-drift` | `created_*` / `updated_*` missing where required | `add-audit-fields` | expand-contract |
| `timestamp-column-drift` | `created_at` beside `inserted_at` | `unify-timestamp-cols` | rename-with-dual-read |
| `column-naming-drift` | two case styles | `unify-column-naming` | rename-with-dual-read |
| `migration-pattern-drift` | no `down`, no reason; transaction or data rules not followed | `unify-migration-pattern` | meta: fix it before merge; once applied, note it in the next migration |
| `object-naming-drift` | index and constraint names in two patterns | `unify-object-naming` | rename-in-place |

**A naming rule binds what was made after it.** Its date is the person's file, its ADR, or `binds from:` on its line (`all` binds everything), never the measured section, which is rewritten on each setup. S2 prints when each pattern was last used: older ones are one summary line, not findings.

## Rank and rules

- Give each finding `integrity_class`, the harm of leaving it: `corrupts-data`, `loses-precision`, `breaks-queries`, `cosmetic` (names always). **Report in that order**, then by table. Give `risk`, the cost of changing: low (rename in place, add a field), medium (column rename, NOT NULL), high (type, charset, collation).
- Never rename a column in one step in production: add, write both, read both, drop later. Never `ALTER COLUMN TYPE` on a large table.
- Rename an index or constraint with the engine's own `RENAME`. Never drop and rebuild one for its name; if it cannot be renamed, defer it.
- One idea per migration, each with a way back or an ADR. High risk: stop on that finding and offer the ADR. Rehearse what is not a rename in place (`migration-rehearsal`).

## Output

Under `/polish` write `ai/polish/_schema-decisions.md`; otherwise a file in a temporary folder, nothing in the repository. One entry per finding:

```yaml
class: schema-consistency
subclass: <one of: nullable-drift | type-drift | timezone-drift | charset-drift |
                   collation-drift | soft-delete-drift | audit-field-drift |
                   timestamp-column-drift | column-naming-drift |
                   migration-pattern-drift | object-naming-drift>
table: <table-name>
column: <column-name OR null for table-level findings>
file: <migration-path:line OR schema-file:line>
canonical: <what the project's convention says>
divergence: <what this column/table does differently>
closure_verb: <one of the verbs below>
migration_strategy: rename-in-place | expand-contract | rename-with-dual-read | meta
risk: low | medium | high
integrity_class: <one of: corrupts-data | loses-precision | breaks-queries | cosmetic>
```

Then `<n> findings: <per integrity_class>` and one line per subclass: found, none, `N/A (engine)`, or not run. Check the file after writing it ([`postcondition-check.md`](../../../../snippets/postcondition-check.md)).
