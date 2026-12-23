---
track: database
purpose: Schema design, migrations, and query performance for the data layer.
essentials:
  agents: [schema-architect, schema-reviewer]
  commands: [add-migration, db-audit]
  skills: [schema-diff, migration-safety, n-plus-one-scan, query-shape-scan]
  rules: [database-principles]
  ai-patterns: [migrations, transaction-isolation, connection-pooling]
---

# Database: essentials manifest

What `/setup-project --minimal` copies. Standard mode copies the whole pack.

- **Agents:** one designs, one judges.
- **Commands:** the most frequent database task, and the periodic check. `/db-audit` carries its own question list, so it works without the other detectors; a class with no detector and no reading is printed `not run`.
- **Skills:** `schema-diff` shows what an entity change means in SQL. `migration-safety` is what `/add-migration` runs. `n-plus-one-scan` (which also holds the stack sheets the others open) and `query-shape-scan` cover the two faults most often written, and backend `add-endpoint`'s floor row 5 needs them.
- **Patterns:** migrations, concurrent writes, connections: the three that take production down.
