---
name: lane-backend
description: Backend build lane of a delivery run. Read by @architect, @implementer and /add-feature for how a backend change is designed, built and checked; not run on its own.
kind: skill
pack: delivery
allowed-tools: Read, Grep, Glob, Edit, Write, Bash
---

# lane-backend: how a backend change is built

`/add-feature` owns the size, the plan, the contract and the verdict. This page owns how a backend builds. Read only your part: design, § Phase 2; code, § Prior-art gate and § Phase 3 to 4; checks, § Phase 6.

**Two siblings settle the shape:** path, names, layers, error envelope, validation, DI, logging, tests. Copy them without asking. A sibling never settles a guarantee: one with no unique constraint, timeout or refusal test is a defect to fix here, not a shape to copy.

Ask a person ([`ask-policy.md`](../../../../snippets/ask-policy.md)) only when there is no sibling at all, the feature cannot be said in today's building blocks (the first job in an app without jobs), or two modules would meet for the first time. A new package, service, store or layer is a decision card ([`decide-before-change.md`](../../../../snippets/decide-before-change.md) § 1, § 8). Anything else: decide, write one line.

## Prior-art gate

Does it exist under another name? Search by what it does: routes, service methods, verbs, table and column names. Found: extend it and name it in the plan. Replacing it, or a second one beside it, needs a written reason; ask only when others rely on what it does today.

## Phase 1: Signals

From the ask, the spec and `CLAUDE.md`: multi-tenant, payment, webhook, AI, real-time, event-sourced, file upload, search, notifications, background job, cross-service call, personal data. Settle them before the design. One found later sends you back to Step 2, never to a patch.

## Phase 2: Signal reads and binding constraints

### Step 1: Signal reads

Read only the rows that apply, in `ai/patterns/`:

| Signal | Read |
|---|---|
| Multi-tenant | `multi-tenancy.md`, `tenant-isolation.md` |
| Payment | `idempotency.md`, the payment domain's rule `payment-idempotency.md` |
| Webhook | `webhook-flow.md` |
| Cross-service call | `outbox.md`, `saga.md`, `circuit-breaker.md`, `idempotency.md`, `api-versioning.md` |
| Event-sourced | `event-sourcing.md`, `cqrs.md` |
| New tables, heavy reads | `migrations.md`, `indexing-strategy.md`, `caching-strategy.md`, `table-partitioning.md`, `sharding-partitioning.md` |
| AI | `prompt-builder.md`, `ai-cost-tracking.md` |
| Security surface | `auth-flow.md`, `zero-trust.md` |
| Signals to emit, deploy change | `structured-logging.md`, `metrics.md`, `tracing.md`; `zero-downtime-deploys.md` |

### Step 2: Binding constraints

These shape the tables and the API. The design states each as met, or waived with a reason.

**Payment, a saved card (no money moves).**
- Never store a card number, security code or track data. The provider's own field takes the card in the client; the server never sees it. A `card_number` or `cvv` column is a HALT.
- Store only `{provider_customer_id, provider_pm_id, brand, last4, exp_month, exp_year}`. More needs a written reason.
- It will be charged later without the buyer: store the consent (mandate) reference given at setup. It cannot be recovered afterwards.
- The provider's customer is per tenant and user, never one for the platform.
- The provider's detach event has a handler, or a removed card fails at charge time.
- One default card: a partial unique index (`UNIQUE (customer_id) WHERE is_default`) or a single-statement swap, never read then write.

**Payment, money moves (charge, capture, refund).** Our idempotency key is stored **before** the provider call, so a retry after a timeout finds the same charge. Money is whole minor units with its currency, never a float. Two at once never pass the amount allowed: check and write under one lock. Only a state that allows it may do it.

**Multi-tenant.** The tenant is resolved once at the edge, never taken from the body, path, query or a plain header. The design says which layer filters: the repository base, or row-level security. Every cache key, event and job carries the tenant.

**Webhook, inbound.** Check the signature on the **raw** body, drop a repeat by the provider's event id, enqueue, then answer. Work before the answer brings the provider's retries down on you.

**Cross-service call.** Timeout, retry, breaker and fallback are in the design. A retry whose receiver has no idempotency key writes twice: say which side owns the key.

**Event-sourced or new tables.** Name the aggregate and its invariants before its columns, and where each is enforced (constraint, model, service). A change to a table with rows is expand, migrate, contract, with old and new code running side by side.

### Step 3: Deep slices and the Dispatch contract

`@architect` owns `design.md`. When a slice needs a specialist that is installed, send it read-only: `api-architect`, `schema-architect`, `telemetry-architect`, `system-architect`, `ui-architect`. Not installed: do that slice from its pack's checklist; never drop it.

**Dispatch contract.** Anyone sent, an architect or a leaf command (`/add-module`, `/add-endpoint`), gets what is already settled and does not work it out again: the `run_id` or spec, the criteria in its part, the signals, the pattern files, the constraints word for word, the sibling's path, and for a leaf its slice of `design.md`. A design silent on a live constraint goes back. One that contradicts it is a HALT.

## Phase 3: Retrieve

Each task: [`phase-3-always-reads.md`](../../../../snippets/phase-3-always-reads.md), `ai/patterns/api-contract.md`, `ai/patterns/error-handling.md`, two siblings in the layer, the module you extend. Not the signal files again.

## Phase 4: Generate

- New module → `module-scaffold`. Endpoint → `/add-endpoint`. Database → `/add-migration`, then `schema-diff`; a table with rows → `migration-rehearsal`.
- Build the Step 2 constraints as designed. Every query filters by tenant. An AI call sets `max_tokens` and logs tokens and cost.
- The acceptance tests are locked: make them pass, never edit them. Add your own for branches they do not reach: boundaries, another tenant refused, a webhook's bad signature and its repeat.
- `python3 .claude/scripts/trace-matrix.py <run_id> --phase=build` leaves no criterion without a test.
- Run `endpoint-test-method` on each new endpoint, `coverage-gap` on the change, `n-plus-one-scan` on a new list.

### New-dependency gate

A package no sibling uses never lands silently. Check the lockfile first. Then `security-auditor` reviews it: last release, open CVEs, license, size, and whether the standard library or a package you have does the job. Not installed: record those facts with the commands that gave them, report `UNREVIEWED(dependency)`, and the run is INCOMPLETE. Record the choice: a PR line, or an ADR when it touches login, crypto, payment or data.

### Sibling-shape halt

Compare each new file with two siblings. It halts when it imports what they do not, uses another error type, DI or validation library, sits on another path, or names things differently. Verdict words: [`sibling-shape-halt.md`](../../../../snippets/sibling-shape-halt.md). `drifted`: reshape it, or write an ADR when the difference is meant and needed.

### Standards gate and floors

[`standards-gate.md`](../../../../snippets/standards-gate.md) with `backend-api`, plus `data` for an entity, migration or query. Any new endpoint, outside call, write or read path, at every size:

- a request count and time for the endpoint; success, failure and time for the call; no secret or personal data in logs;
- `/security-audit --working-tree` once; a blocker stops the run. Not installed: `UNREVIEWED(security)`, INCOMPLETE.

## Phase 5: Update

`ai/status.md`, `ai/modules.md` for a new module, an ADR for a decision, `Spec: <Spec-ID>` everywhere when there is one.

## Phase 6: Validate

Readers, sent once and together (which sizes: `/add-feature`):

| Touched | Reader |
|---|---|
| Always | `code-reviewer`, `test-reviewer`, `doc-drift-scan` |
| Backend code | `api-reviewer` |
| Entities, migrations | `schema-reviewer` |
| Queries, indexes, routes to the database | `performance-optimizer`, `query-optimizer` |
| Events, queues, other services | `resilience-reviewer` |
| Logs, metrics | `observability-reviewer` |
| Payment | `code-reviewer` with the lens `payment-review` |
| Login, crypto, secrets, tenant, AI | inside the one `/security-audit --working-tree`, never beside it |

A reader that is not installed: `UNREVIEWED(<axis>): <name> not installed (<pack> pack)`, INCOMPLETE, name `/setup-project --include=<pack>`. Never grade it yourself. Read findings from the run's `reviews/*.json`, not from prose; a confirmed IMPORTANT one stops the run; after a fix, run that reader again.

New errors have an alert or a written "none needed", the correlation id passes through, hot paths have spans. A gap: `/add-telemetry`, or add it by hand with what the project has.

By signal, when installed, else run the check by hand and say `SKIPPED`: AI `/prompt-eval` and `/token-audit`; webhook `/simulate-webhook`; tenant `/tenant-leak-audit`; public API `api-snapshot`; cross-service a `chaos-test` ticket for staging.

Built from a spec, or it needs a release note: [`lane-spec-full.md`](../../../../snippets/lane-spec-full.md).

## Phase 7: Improve

`/learn-from-task`. A shape seen three times goes to `ai/dynamic/learned-patterns.md`.

## Hard rules

- No criterion ships without a named test; no endpoint, call or write without a signal; nothing with a security blocker open.
- Size cuts ceremony, never the baseline.
- `/fix-bug` for what already exists and fails; `/analyze-module` first on a module nobody touched lately.
