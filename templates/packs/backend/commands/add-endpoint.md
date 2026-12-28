---
description: "Adds a route, endpoint, webhook receiver or queue handler to a module that exists: code, tests, signals and docs in the shape of its siblings, proved on the running app. A new module is /add-module; work across modules is /add-feature."
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task, Skill]
---

# /add-endpoint <module> <METHOD> <path> [purpose]

One endpoint, built like its neighbours and proved on a running app. A fault in an existing route is `/fix-bug`.

**Called from `/add-feature`** with its requirements and design: use them, skip steps 1 and 2 and the design in step 3, and still run every check from step 5 on.

## Steps

1. **Does it exist already?** Search by behaviour (paths, handler names, domain verbs), not by name. A near copy: stop, show it, and ask whether to extend it, replace it or build a parallel one.
2. **Say what you will mirror**: four lines, each with a `path:line` from a sibling: request, response, who may call it, side effects. Ask the user only when no sibling exists, when the route needs a permission no sibling uses, or when it causes a first outbound call, event, payment or message ([`ask-policy.md`](../../../snippets/ask-policy.md)). Everything else follows the sibling in silence.
3. **Pick the weight.**

| Weight | When | What it adds |
|---|---|---|
| Light (the default) | mirrors one sibling | code and tests |
| Middle | a new DTO shape, query or event | a short plan in the pull request; `n-plus-one-scan` on a new list or query |
| Heavy | a new permission, money, several tenants, a schema change, several modules, a breaking change | design by `@api-architect`, then the reviewers below; an ADR when the choice will bind others |

   A migration goes through `/add-migration`. A package no sibling uses is reviewed first and named in the pull request.
4. **Run the standards gate** ([`standards-gate.md`](../../../snippets/standards-gate.md)) with `backend-api`, plus `data` when a table is touched. Its rows outrank the sibling: a guarantee the sibling lacks is built here, not copied as missing.
5. **Write it**, in the module's own shape. What gets missed:
   - `null` on an optional field is refused unless clearing is documented; a boolean or number in a query has an explicit conversion; named fields are copied to the entity, never the whole body.
   - Create 201 with a `Location` that opens the new row; an action 200; queued work 202 with a status URL; unknown id 404; conflict 409.
   - Several writes are one transaction, with no outside call inside it. Each new error type has an arm in the shared handler.
   - Rate, errors and duration for the route, a log line with the correlation id, a trace span.
6. **Add what the kind of endpoint needs**, from its page in `ai/patterns/`: several tenants `multi-tenancy.md` · retried POST, payment or bulk `api-contract.md` · list `pagination.md` · incoming webhook `webhook-flow.md` · queued work `async-job-offload.md` · public or costly `rate-limiting.md` · two writers at once `conditional-requests.md` · stream `response-streaming.md`, with `@websocket-engineer` · upload `file-upload.md`. A URL the user gave (public addresses only, checked after DNS, no redirect to a blocked one) and rights, exports or payment changes (an append-only audit row: who, what, before, after) follow the security pack.
7. **Test on the app that ships**: success with the row read back, invalid body at the status the project's handler gives (cite the line), 401, 403 for a signed-in caller without the right, 404, 409 where one can happen, and each need from step 6.
8. **Check what you wrote.** Run `validation-boundary-scan`, `edge-error-scan`, `http-contract-scan` and, for money, ids or times, `wire-format-scan` on the new files, and `api-snapshot` for a breaking change (a retired route announces itself with `Deprecation` and `Sunset`). Fix every row on your own lines. Lint and typecheck.
9. **Review** (middle and heavy): `@api-reviewer`, which fills the ledger below; `@test-reviewer`; `@schema-reviewer` when the database is touched; one `/security-audit --working-tree`; `@websocket-engineer` for a stream; `payment-review` for money. An agent that is not installed leaves its part **not reviewed**: say so and end INCOMPLETE. You do not grade your own work.
10. **Record it**: the API document or spec, `ai/status.md`, an ADR if one was due, then `/learn-from-task`.

## Production-readiness gate

An answer of 200 is the floor. Each row is `MET` with a `path:line` or a test that ran green in this run, `n-a` with the reason, or `UNMET`:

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
