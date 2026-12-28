# Glossary

Filled from `business-domains/<domain>/glossary.md` when `/setup-project` detects a domain; a new aggregate root adds its row.

## Core entities

| Entity | Owns | Key fields | Lifecycle |
|---|---|---|---|
| `<EntityName>` | <what it represents> | `id, ...` | <state machine> |

## Vocabulary distinctions (don't conflate)

- **<TermA>** vs **<TermB>** — <distinction>

## Status state machines

```
<state> → <state> → <state>
   ↓
<terminal-state>
```

## Multi-tenancy variant (if multi-tenant)

- Boundary: <single-tenant | per-tenant | per-region | none>
- Scope of every entity: <does each entity belong to a tenant?>
