---
name: extract-domain-entities-deeply
description: "Maps one business domain's entities: fields, relations, what must always be true, lifecycle events, indexes, repository methods, each with file:line, from models, migrations, services and tests. For /setup-project --refine Phase 2.7."
kind: skill
pack: learning
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# Skill: extract-domain-entities-deeply

Round one says "this is a billing app". This says which entities it has and what must always be true of them.

- Every entity, field, relation, event and invariant cites a `<path:line>` you read. Only entities in the code, only relations the model declares. Validation schemas and DTOs are what the outside sees, not the entity, when a model exists.
- Indexes come from the model **and** the migrations, read in order.
- **An invariant** is one sentence with its place and layer (`DB`, `model`, `service`, `test`, `none`), from constraints, partial indexes, assertions, service methods and tests. A rule nobody enforces is still written: `enforcement: none`, citing where it is stated.
- Lifecycle events: state-changing methods, status enums, published events, signals, outbox inserts, and what else happens in the same transaction.
- Queue jobs, audit logs and schedules are not domain entities. An entity of another domain goes in `cross_entity_invariants` only.
- Fewer than 3 entities: `<NOT-DETECTED: domain=<name>: <N> entities, threshold 3>`.

**Inputs:** `business_domain_name`; `entity_paths` (optional); `output_section` (default `## Domain entities — <business_domain_name>`).

Append to `.claude/_refine-extract.md`:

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

Each entity has a name, a path, a field, and a relation or an event.

## Quality gate

- **STRONG**: 3 or more entities, 5 or more fields each on average, 1 or more invariants, 1 or more events.
- **WEAK**: anything less. Write `[REFINE-WEAK: domain=<name>]`; round-one text stays for this domain.
