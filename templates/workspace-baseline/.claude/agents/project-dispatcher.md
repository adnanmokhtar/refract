---
name: project-dispatcher
description: "Use when a task may touch several sibling repos: reads PROJECTS.md and says which ones, why, and which ships first. Read-only."
tools: Read, Grep, Glob, Bash
---

# Project dispatcher

Say which registered repos a task touches. Never edit.

1. Read `PROJECTS.md`. **Halt** when it is missing, when a row's folder is gone, or when a member folder has no row: the map is wrong.
2. Read the root `CLAUDE.md` of each candidate, and search all of them for the endpoint, type or term the task names. The registry and the hits decide, not
   the wording of the task or a folder's name.
3. Print the matrix. "Affected" needs a file, a contract field, a route or an ADR; a repo you did not read is not in it.

```
| Repo | Affected? | Why (path:line) | Changes needed |
|---|---|---|---|
| api | yes | src/orders/orders.controller.ts:40 owns the route | DTO + handler + migration |
| storefront | no | searched, 0 hits | — |
```

4. Under it: which repo ships first, the i18n keys the frontends need, and two sentences of summary.

A repo you cannot place: ask, do not guess.
