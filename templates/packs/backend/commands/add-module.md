---
description: "Use when asked to add, create or scaffold a new backend module or resource with its own table: entity, use cases, repository, routes, migration, wiring and tests, in the shape of an existing module. One more route on a module is /add-endpoint."
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task, Skill]
---

# /add-module <name> [--plan]

Creates a complete module that looks like its neighbours. `--plan` writes the plan and stops before any edit ([`plan-flag.md`](../../../snippets/plan-flag.md)).

**Called from `/add-feature`** with its requirements and design: use them, skip steps 1 and 2 and the design in step 5, and still run every check.

## Steps

1. **Does it exist already?** Search entities, tables, columns and domain verbs by behaviour. A near copy: stop, show it, and ask whether to extend it, replace it or build a parallel one. Shared helper code goes to the shared library, not a module.
2. **Pick the sibling module** closest in kind (tenants, HTTP, queue, jobs) and read every file: layers, wiring, error type, validation library, mapper, tests, migration. Layout, names and style follow it without a question. Ask only when there is no module yet, when the module needs a primitive the project has never used, or when it makes two modules depend on each other that did not before ([`ask-policy.md`](../../../snippets/ask-policy.md)).
3. **Decide its operations before any code.** Copying a sibling's five routes onto a record that must never change is a mistake no later check catches. Write down:
   - **The root**: the one entity whose identity it owns. Children with no life of their own get no routes.
   - **What must always be true** after every operation, and where each is enforced: a constraint, a transition guard or the transaction. One with no place to live is not done.
   - **Each operation, admitted or left out with a reason:**

| Operation | Leave it out when | Instead |
|---|---|---|
| Create | records only arrive from a provider, import or event | an inbound handler |
| List | listing itself leaks | read one, by an id the caller owns |
| Read one | write-only data | |
| Update | the record is fixed once made, or only its status moves | a new record that reverses it, or named actions (`POST /:id/cancel`) |
| Delete | money, audit or append-only records | a status such as void; a soft delete is filtered in every read |

   "The sibling has them" is no reason for an update or a delete.
4. **Pick the weight.** Light (default): mirrors one sibling. Middle: one new thing (webhook, model call, payment, queue): a short plan. Heavy: the first of its kind, several modules, a new layer, writes across tenants: the design in step 5, reviewers and an ADR. A package no sibling uses is reviewed first and named in the pull request.
5. **Heavy only: design** with `@api-architect` (layout, contract, use cases), `@schema-architect` (table, indexes, migration), `@telemetry-architect` and `@test-engineer`, in parallel. Show the result and wait for a yes.
6. **Run the standards gate** ([`standards-gate.md`](../../../snippets/standards-gate.md)) with `backend-api` and `data`. Every natural key from step 3 gets a unique constraint in the migration. Its rows outrank the sibling.
7. **Generate with `module-scaffold`**, passing the name, the sibling, the tenant and soft-delete choices, the design, and the operations admitted in step 3. That skill owns the file list. Then add what the module's kind needs, from the table in [`add-endpoint.md`](add-endpoint.md) step 6, and the signals: a log at each state change, rate, errors and duration for each route, a span for each outside call.
8. **Compare with the sibling, file by file.** Stop when the module has a path the sibling layout does not have, a library or error type the siblings do not use, other naming, or a missing layer. Reshape it. A difference you mean to keep needs an ADR and the heavy weight.
9. **Prove it on the app that ships.** Migration up, down and up on a scratch database; the app starts with the module wired; the unit, integration and end-to-end tests run, with a cross-tenant test where there are tenants. Run `validation-boundary-scan`, `edge-error-scan`, `http-contract-scan`, and `wire-format-scan` for money, ids or times, on the new files; `schema-integrity-scan` and `n-plus-one-scan` where installed. Fix every row on your own lines.
10. **Review** (middle and heavy): the reviewers of [`add-endpoint.md`](add-endpoint.md) step 9, plus `@architecture-reviewer` for a new dependency between modules. An agent that is not installed leaves its part not reviewed: say so.
11. **Record it**: the module's row in `ai/modules.md`, `ai/status.md`, the spec, the new operation and rule words in the glossary, an ADR if one was due, then `/learn-from-task`.

## Gate

Fill the Production-readiness gate of [`add-endpoint.md`](add-endpoint.md) **once for each route**. The module is as ready as its worst route.

## Output

```
Module added: <name>   mirrors <sibling>
Root: <entity>   Always true: <rule → where enforced> …
Operations: <admitted> · left out: <operation: reason> …
Files: …   Migration: up, down, up on <engine>   Tests: <n> run, <n> green
Ledger, per route: <METHOD path> 1 MET … 7 …
Sibling comparison: aligned | drifted <file: how> | no sibling
Verdict: PRODUCTION-READY | INCOMPLETE: <each unmet row and the next step>
```
