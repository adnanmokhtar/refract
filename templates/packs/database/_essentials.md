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

What `/setup-project --minimal` copies; standard mode copies the whole pack.

- `/db-audit` carries its own question list, so it works without the other detectors: a class nobody read is printed `not run`.
- `migration-safety` is what `/add-migration` runs. `n-plus-one-scan` also holds the stack sheets the other skills open. With `query-shape-scan` it covers the two faults most often written, and backend `add-endpoint`'s floor row 5 needs both.
- The three patterns are the ones that take production down.
