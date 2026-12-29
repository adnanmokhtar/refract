---
paths:
  - "**/migrations/**"
  - "**/migrate/**"
  - "**/alembic/versions/**"
  - "**/prisma/migrations/**"
  - "**/db/migrate/**"
---

# Rule: Migration safety

- A migration that ran on any shared environment is never edited: a mistake is fixed by a new one.
- The running release must work before, during and after it: add, backfill, then drop in a later release, once no code reads the old shape.
- `down` returns the schema to where it was, or a comment says why it cannot.
- A backfill that can run long never shares a transaction with DDL that takes a heavy lock. An index on a large table is built online, in its own migration.
- One change per file, named with the tool's own ordering key.
- Not sure which lock a statement takes on this engine: the `migration-safety` skill when installed, else its documentation, never memory.
