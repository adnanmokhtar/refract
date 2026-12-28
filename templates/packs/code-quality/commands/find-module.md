---
description: "Finds where a module, feature or concept lives in the codebase, with its related files, tests and tables. Read-only, seconds."
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# /find-module <name|concept>

Every path printed was seen on disk in this run; a guess is labelled a suggestion. A bare common noun (`user`, `order`, `item`) gives noise: ask for a qualifier.

- Search folders, files, definitions and text (settings, translations, comments), without dependency, build and `.git` folders.
- `ai/modules.md`, if it exists, says who owns the concept. The folder it names is gone: one line in `ai/dynamic/drift-log.md`; never edit the map.
- Nothing found: try other names for the same idea yourself ("subscription", "membership", "plan") before you say so.
- Order: exact folder or file name, where it is defined, part of a path, text. A tie: the registered owner, then the most imported, then print both.

No agents, no opinion on the code.

```
Query: subscription
Primary:   src/modules/subscriptions/   14 files · in ai/modules.md: yes
Related:   src/shared/guards/subscription-active.ts · src/modules/billing/ (4 files)
Database:  migrations/20250310-subscriptions/
Tests:     18 files in the module, 1 in e2e/
Same shape: src/modules/orders/, src/modules/invoices/
```

```
Query: refunds
Not found. Searched: refund, credit note, reversal.
Suggested (not there yet): src/modules/refunds/, shaped like src/modules/orders/
```
