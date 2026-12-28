---
name: extract-flows-deeply
description: "Follows five or more business and admin flows (checkout, refund, nightly job) from trigger to last side effect, with file:line steps, error paths, idempotency and transaction, for ai/business-flows.md. For /setup-project --refine Phase 2.9."
kind: skill
pack: learning
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# Skill: extract-flows-deeply

A flow is something a person would name: checkout, refund, nightly rebuild. It goes to `_refine-extract.md` § Flows; Phase 4.7-DEEP then puts it into **`ai/business-flows.md`** (a flow already there gains the steps, error paths and transaction), and into `ai/runbooks/<flow>.md` only with `--include-runbooks`.

- Every step is `<file:function:line>`, from code you read to the end; side effects come from the method body, never from a class name. Every error path has `raised_at` and `caught_at`, and is followed as far as the good path.
- Two flows that share a middle are two flows. HTTP, queue and scheduled handlers are traced apart.
- Idempotency `none` is a fact to report, not always a fault. Which outside calls sit inside the transaction, or before it, is what a new developer gets wrong.
- Fewer than 5 can be traced: `<NOT-DETECTED: flows: <N> below threshold 5: <reason>>`.

**Inputs:** `flow_count` (default 5); `flow_hints` (optional: these first); `output_section` (default `## Flows`).

**Choose** 3 or more that users feel and 2 or more internal ones, from five places, recording which gave something and which were empty (one source alone gives a one-sided list): `lifecycle-events` from Phase 2.7; `docs` ("How X works", "Lifecycle"); `tests` (e2e file names); `apm` (named transactions in monitoring config); `coverage` (most tested or most changed endpoints).

Append to `.claude/_refine-extract.md`:

```yaml
extraction_date: <YYYY-MM-DD>
flow_count: <N>
strong_signals: ["business-flows", "admin-flows", "idempotency", "side-effects"]
discovery_sources: [<…>]
discovery_sources_absent: [<…>]
flows:
  - name: <checkout>
    classification: <business-critical|admin-internal>
    trigger: <HTTP POST /path | cron `0 2 * * *` | queue `topic`>
    entry_point: <file:line>
    middleware_chain: [<file:line>]
    steps:
      - { file: <file:function:line>, does: <one sentence>, side_effects: [<…>] }
    error_paths:
      - { condition: <…>, raised_at: <file:line>, caught_at: <file:line>, response: <…> }
    idempotency: <key-mechanism|unique-constraint|outbox|none>
    transaction_boundary: <file:line, or "no explicit boundary">
    total_side_effects: { db_writes: {<Entity>: <n>}, external_calls: [<…>], queue_publishes: [<…>], emails_sent: <n> }
    concurrency: <sequential|batched|parallel|mixed>
    notes: <what would surprise a new developer, e.g. the card is charged before the order is saved>
```

## Quality gate

- **STRONG**: 5 or more flows, all fields filled, 3 or more business-critical.
- **WEAK**: fewer, or several with no steps. Write `[REFINE-WEAK: flows-coverage]`.
