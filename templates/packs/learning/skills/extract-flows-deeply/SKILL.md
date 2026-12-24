---
name: extract-flows-deeply
description: Use in /setup-project --refine Phase 2.9 to follow five or more business and admin flows (signup, checkout, refund, nightly job) from trigger to last side effect, with file:line steps, error paths, idempotency and transaction, into `.claude/_refine-extract.md` and then ai/business-flows.md.
kind: skill
pack: learning
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# Skill: extract-flows-deeply

A flow is something a person would name: checkout, refund, nightly rebuild.

## Mechanical halt

- Every step is `<file:function:line>`, from code you read to the end. Every error path has `raised_at` and `caught_at`.
- Side effects come from the method body, never from a class name.
- No "the usual middleware", "appears to be transactional".
- Two flows that share a middle are two flows. HTTP, queue and scheduled handlers are traced apart.
- Fewer than 5 can be traced: `<NOT-DETECTED: flows: <N> below threshold 5: <reason>>`.

## Where the output lands

`_refine-extract.md` § Flows. Phase 4.7-DEEP then puts it into **`ai/business-flows.md`**: a flow already there gains the steps, error paths and transaction; a new one is added. `ai/runbooks/<flow>.md` only with `--include-runbooks`.

## Inputs

`flow_count` (default 5); `flow_hints` (optional: these first); `output_section` (default `## Flows`).

## Procedure

### Step 1: Choose
Look in all five places and record which gave something:
1. `lifecycle-events` from Phase 2.7.
2. `docs`: "How X works", "End-to-end", "Lifecycle".
3. `tests`: e2e and integration file names.
4. `apm`: named transactions in monitoring config.
5. `coverage`: most tested or most changed endpoints.

Take 3 or more that users feel and 2 or more internal ones. One source alone gives a one-sided list (tests show what is tested), so the header names the sources used and the empty ones.

### Step 2: Follow each
1. Trigger and entry.
2. Steps in order, one line each: what it does.
3. Side effects per step: database writes, outside calls, queue, cache, files, messages.
4. Error paths: what is raised, where it is caught, what the user gets. Follow them as far as the good path.
5. Idempotency: a key, a unique constraint, an outbox, or `none`. `none` is a fact to report, not always a fault.
6. Transaction: where it opens and closes, and which outside calls sit inside or before it.
7. One at a time, in batches, or in parallel.

### Step 3: Append to `.claude/_refine-extract.md`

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
