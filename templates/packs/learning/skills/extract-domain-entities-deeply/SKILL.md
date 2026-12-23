---
name: extract-domain-entities-deeply
description: Use in /setup-project --refine Phase 2.7, once per business domain, to map its entities (fields, relations, invariants, lifecycle events, indexes, repository methods), each with file:line, from models, migrations, services and tests into `.claude/_refine-extract.md`.
kind: skill
pack: learning
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# Skill: extract-domain-entities-deeply

Round one says "this is a billing app". This says which entities it has and what must always be true of them.

## Mechanical halt

- Every entity, field, relation, event and invariant cites a `<path:line>` you read. No "etc.", "usual fields", "appears to be".
- Only entities in the code. Only relations the model declares. A rule nobody enforces is still written: `enforcement: none`, citing where it is stated.
- Queue jobs, audit logs and schedules are not domain entities. An entity of another domain goes in `cross_entity_invariants` only.
- Fewer than 3 entities: `<NOT-DETECTED: domain=<name>: <N> entities, threshold 3>`.

## Inputs

`business_domain_name`; `entity_paths` (optional); `output_section` (default `## Domain entities — <business_domain_name>`).

## Procedure

### Step 1: Find the definitions
1. ORM models, as this stack writes them (`models.Model`, `DeclarativeBase`, `@Entity`, `schema.prisma`, `Schema()`, `pgTable`, `gorm:` tags, `DbSet<T>`, `ApplicationRecord`).
2. Schema files and SQL.
3. Validation schemas and DTOs: what the outside sees. They are not the entity when a model exists.
4. Migrations, in order: added, dropped, renamed, retyped columns.

### Step 2: Read each entity in full
Fields (type, null, default, validation, column name), relations (target, kind, on delete), indexes (from the model **and** the migrations), computed properties, save hooks, methods that sound like the business (`finalize`, `cancel`, `fulfill`).

### Step 3: Lifecycle events
State-changing methods, state-machine libraries, status enums, published events, signals, outbox inserts. For each: name, what triggers it, where it is emitted, what else happens in the same transaction.

### Step 4: Invariants
Check and unique constraints, partial indexes, assertions, validation hooks, service methods that enforce a rule, tests that assert something always holds. One sentence, where, and the layer: `DB`, `model`, `service`, `test`, `none`.

### Step 5: Repositories
Query methods, custom query sets, views, stored procedures. They show which fields are filtered and sorted most.

### Step 6: Tests
Factories, lifecycle tests, fixtures. One sentence per entity: what the tests protect.

### Step 7: Write the section

```yaml
business_domain: <name>
extraction_date: <YYYY-MM-DD>
entity_count: <N>
strong_signals: ["entities", "relationships", "invariants", "lifecycle"]   # those that are strong
entities:
  - name: <ClassName>
    path: <file:line>
    purpose: <one sentence>
    fields:
      - { name: <field>, type: <type>, nullable: <bool>, default: <value>, notes: <validation> }
    relationships:
      - { to: <Entity>, kind: <OneToMany|…>, on_delete: <CASCADE|RESTRICT|…> }
    invariants:
      - statement: <one sentence>
        enforcement: <DB|model|service|test|none>
        citation: <file:line>
    lifecycle_events:
      - { event: <name>, trigger: <method>, emitted_at: <file:line>, side_effects: [<…>] }
    indexes:
      - { fields: [<…>], type: <btree|unique|partial|…>, cited: <migration file:line> }
    repository_methods:
      - <Repository.method> at <file:line>
    tested_for: <one sentence>
cross_entity_invariants:
  - statement: <e.g. the lines of an invoice add up to its total>
    enforcement: <file:line>
```

### Step 8: Check, then append to `.claude/_refine-extract.md`
- Each entity: name, path, a field, and a relation or an event.
- Each invariant has its citation. Each entity name is in the Step 1 list.

## Quality gate

- **STRONG**: 3 or more entities, 5 or more fields each on average, 1 or more invariants, 1 or more events.
- **WEAK**: anything less. Write `[REFINE-WEAK: domain=<name>]`; round-one text stays for this domain.
