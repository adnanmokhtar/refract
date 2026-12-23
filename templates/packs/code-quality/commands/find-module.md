---
description: Find where a module, feature or concept lives in the codebase, with its related files, tests and tables. Read-only, seconds.
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# /find-module <name|concept>

Every path printed was seen on disk in this run. A guess is labelled a suggestion. A bare common noun (`user`, `order`, `item`) gives noise: ask for a qualifier.

1. Search four ways at once, without dependency, build and `.git` folders:
   - folders: `find . -type d -iname "*<name>*"`
   - files: `find . -type f -iname "*<name>*"`
   - definitions: `rg -n "(class|interface|type|function|const|enum|def|func|struct)\s+<Name>" .`
   - text: `rg -nF "<name>" .` (settings, translations, comments)
2. Read `ai/modules.md` if it exists: who owns the concept, and does that folder exist? If not, add one line to `ai/dynamic/drift-log.md`; never edit the map.
3. Nothing found: try other names for the same idea yourself ("subscription", "membership", "plan") before you say so.
4. Order: exact folder or file name, then where it is defined, then part of a path, then text. A tie: the registered owner, then the most imported. Still a tie: print both.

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
Near it: src/modules/orders/ (confirm who owns refunds)
```
