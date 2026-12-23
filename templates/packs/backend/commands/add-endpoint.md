---
description: "Use when asked to add a route, endpoint, webhook receiver or queue handler to a module that already exists: DTO, use case, handler, tests, signals and docs in the shape of its siblings. A new module is /add-module; work across modules is /add-feature."
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task, Skill]
---

# /add-endpoint <module> <METHOD> <path> [purpose]

Adds one endpoint to an existing module, built like its neighbours and proved on a running app. A fault in an existing route is `/fix-bug`.

**Called from `/add-feature`** with its requirements and design: use them, skip steps 1 and 2 and the design in step 3, and still run every check from step 5 on.

## Steps

1. **Does it exist already?** Search by behaviour (paths, handler names, domain verbs), not by name. A near copy: stop, show it, and ask whether to extend it, replace it or build a parallel one.
2. **Read the siblings, then say what you will mirror.** Every file of the module, and one or two handlers. Print four lines, each with a `path:line`: request, response, who may call it, side effects. Ask the user only when no sibling exists, when the route needs a permission no sibling uses, or when it causes a first outbound call, event, payment or message ([`ask-policy.md`](../../../snippets/ask-policy.md)). Everything else follows the sibling in silence.
3. **Pick the weight.**

| Weight | When | What it adds |
|---|---|---|
| Light (the default) | mirrors one sibling | code and tests |
| Middle | a new DTO shape, query or event | a short plan in the pull request; `n-plus-one-scan` on a new list or query |
| Heavy | a new permission, money, several tenants, a schema change, several modules, a breaking change | design by `@api-architect`, then the reviewers below; an ADR when the choice will bind others |

   A migration goes through `/add-migration`. A package no sibling uses is reviewed first (kept up, licence, size, can the standard library do it) and named in the pull request.
4. **Run the standards gate** ([`standards-gate.md`](../../../snippets/standards-gate.md)) with `backend-api`, plus `data` when a table is touched. Its rows outrank the sibling: a guarantee the sibling lacks is built here, not copied as missing.
5. **Write it**, in the module's own shape and layers:
   - **Request:** a class the validation step can see; a rule on every field; nested rule and type together; `null` refused on an optional field unless clearing is documented; an explicit conversion for each boolean and number in a query. Copy named fields to the entity, never the whole body.
   - **Handler:** thin. Permission, DTO, one use case, mapper, the project's envelope. Never an ORM entity.
   - **Status:** create 201 with a `Location` that opens the new row; read, update and action 200; delete 204 with no body; queued work 202 with a status URL; unknown id 404; conflict 409.
   - **Use case:** one purpose, no HTTP or ORM types. Several writes are one transaction, with no outside call inside it.
   - **Errors:** the project's error types, each with an arm in the shared error handler.
   - **Signals:** rate, errors and duration for the route, a log line with the correlation id, a trace span.
6. **Add what the kind of endpoint needs**; the pattern file has the detail:

| Kind | Needs | Pattern in `ai/patterns/` |
|---|---|---|
| Several tenants | every query and key scoped to the tenant of the session; a cross-tenant test | `multi-tenancy.md` |
| Retried POST, payment | `Idempotency-Key` stored per caller with the body's hash; the provider's key passed on | `api-contract.md` |
| List | default and maximum page size; an order that ends in a unique column | `pagination.md` |
| Incoming webhook | signature checked on the raw body before anything; once per event id | `webhook-flow.md` |
| Queued work | a status route; the consumer safe to run twice; a dead letter | `async-job-offload.md` |
| Bulk | a size cap; all or nothing, or a result for each item (207) | `api-contract.md` |
| Public or costly | a rate limit answering 429 with `Retry-After`; a body size cap; what happens when the limiter store is down | `rate-limiting.md` |
| Two writers at once | `ETag` and `If-Match`: 412 when stale, 428 when absent | `conditional-requests.md` |
| Stream | `@websocket-engineer`; idle and total timeouts; stop the work when the client leaves | `response-streaming.md` |
| Upload | type, size and content checked; the file never named by the client | `file-upload.md` |
| Fetches a URL the user gave | public addresses only, checked after DNS, no redirect to a blocked one | security pack |
| Rights, exports, payment changes | an append-only audit row: who, what, before, after | security pack |

7. **Test on the app that ships**: success with the row read back, invalid body at the status the project's handler gives (cite the line), 401, 403 for a signed-in caller without the right, 404, 409 where one can happen, and each need from step 6. A test asserts the answer, not a mock.
8. **Check what you wrote.** Run `validation-boundary-scan`, `edge-error-scan`, `http-contract-scan` and, for money, ids or times, `wire-format-scan` on the new files, and `api-snapshot` for a breaking change (a retired route announces itself with `Deprecation` and `Sunset`). Fix every row on your own lines. Lint and typecheck.
9. **Review** (middle and heavy): `@api-reviewer`, which fills the ledger below; `@test-reviewer`; `@schema-reviewer` when the database is touched; one `/security-audit --working-tree`; `@websocket-engineer` for a stream; `payment-review` for money. An agent that is not installed leaves its part **not reviewed**: say so and end INCOMPLETE. You do not grade your own work.
10. **Record it**: the API document or spec, `ai/status.md`, an ADR if one was due, then `/learn-from-task`.

## Production-readiness gate

An answer of 200 is the floor, not the end. Each row is `MET` with a `path:line` or a test that ran green in this run, `n-a` with the reason, or `UNMET`:

| # | Row | Met by |
|---|---|---|
| 1 | Input checked at the edge | invalid body and `{"<optional>": null}` tests |
| 2 | One error shape | the handler's line; validation and unknown route included; no stack or personal data |
| 3 | Transaction boundary | the place it opens; `n-a` for one write |
| 4 | Safe to repeat | a replay test; `n-a` when a repeat does no harm |
| 5 | Bounded reads | no query per row; a test that an over-large page is cut |
| 6 | Permission, not only sign-in | the 403 test; a 401 alone does not count |
| 7 | Log, metric and trace | each found in the diff, not in a plan |
| 8+ | Every other row the standards gate fired | as that row says |

A test that could not run here is `SKIPPED: <command to run>`.

## Output

```
Endpoint added: <METHOD> <path>   mirrors <path:line>
Files: …   Tests: <n> run, <n> green
Ledger: 1 MET <evidence> · 2 … · 7 …
Review: <APPROVE | REQUEST_CHANGES | not reviewed: agent>   Breaking: no | yes → ADR
Verdict: PRODUCTION-READY | INCOMPLETE: <each unmet row and the next step>
```

`PRODUCTION-READY` needs every row MET or `n-a`. INCOMPLETE is an honest end; never write the first over the second.
