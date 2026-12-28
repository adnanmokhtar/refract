---
name: trace-propagation-scan
description: "Checks tracing, or why a trace is broken, empty or missing its errors: context lost over queues, async work and calls, a late SDK start, unended spans, unsafe sampling. Not the collector config (telemetry-config-scan)."
kind: skill
pack: observability
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: trace-propagation-scan

Find where a trace splits, never starts, or drops the errors people need. Such spans still export, so dashboards stay green. The SDK defaults are safe (`parentbased_always_on`, `tracecontext,baggage`): most faults are a safe default overridden, or a hop the default cannot see. Read-only.

**About 40 files or fewer: read every file whole and put each class to it.** Larger: `bash <this skill's folder>/scripts/trace-propagation-scan.sh [root]` from the repository root; the group number is the class. `NOT-RUN` was not looked at.

**Gate** (`0a`, `0b`). No tracer dependency, no agent or wrapper in a start command, no exporter endpoint, no tracker with a `traces*` key: `N/A (no tracing SDK)` for every class except the flush half of §5 and the promise half of §10.

`0c` lists every process and its start command. Follow each queue consumer in `2b` back to whoever enqueues for it: helpers hide producers from a search. The file of the stack found: [node](references/node.md), [python](references/python.md), [go](references/go.md), [jvm](references/jvm.md), [dotnet](references/dotnet.md). Does auto-instrumentation cover **this** client at the version in the lockfile? Settle it before a finding. Fifty calls through one wrapper are one finding.

## Classes (the number is the §)

1. **Context lost inside the process** (medium; high on payment, auth, consumer paths). Missed: a module-level timer that drains a buffer.
2. **Context lost across a queue** (high): put in the message **and** restored, in processes that load the SDK. A span link in a batch consumer is right.
3. **An outbound call or query with no client span** (medium; high across services): a hand-picked instrumentation list that leaves out a client in use; a header allow-list that drops `traceparent` after a manual inject. An allow-list **above** an instrumented transport is safe.
4. **A span never ended, or its error not recorded** (medium; high for a request or consumer root).
5. **The SDK starts late, in the wrong process, or is not flushed** (high; flush medium): the framework imported before the tracing file; a worker or cron that never loads it; ESM with no loader hook; a provider built before a pre-fork server forks; no `shutdown()` on SIGTERM. A blocker when a runbook tells on-call to open the trace and no span exists.
6. **Propagators or names that do not match** (medium): a table per service from the config production loads. No name missing (`unknown_service`) or used twice.
7. **A span named from data** (medium). Also a boundary span (publish, consume, outbound) with no `kind`.
8. **Old attribute names** (medium): written by code, or read by a dashboard or rule, while the installed version emits the new ones, so the panel is empty. Table: `ai/patterns/tracing.md`. Safe: a declared `OTEL_SEMCONV_STABILITY_OPT_IN` window.
9. **Sampling without a parent, or everything sampled** (medium; low for cost): a ratio not wrapped in ParentBased cuts traces in half; rate 1.0 in production with no stated budget.
10. **Errors promised but not kept; services that sample differently** (medium): a document says every error is traced, and only a head ratio exists, with no tail policy and no tracker. A sampler before `spanmetrics` or `servicegraph` makes the counts wrong.

Not here: trace ids in logs → `log-signal-scan` §8. The rest of the collector → `telemetry-config-scan`. Personal data in a span → security `data-exposure-scan` § 6. No tracing at all → `/add-tracing`.

## Prove it

`V194` to `V197` in [`proof-oracles.md`](../../../../snippets/proof-oracles.md): an in-memory exporter **with the bootstrap file production uses** and a real broker (a mocked queue proves nothing about headers). A start command outside the repository leaves §5 *unconfirmed*.

## Output

The gate, one line per finding, one per class, all ten:

```
gate: open (api/package.json:11 sdk-node 0.206)
api/src/main.ts:3 [report-with-fix] high §5: './tracing' is imported after @nestjs/core and the start command has no --require, so requests have no server span.
  Fix: CMD ["node","--require","./dist/tracing.js","dist/main.js"]. Proof: V196, 0 server spans today.
Class coverage: §1 checked (5 hits, 1 finding) · §2 checked (7, 1) · §9 checked (10, 0; 3 development files) · §10 not run (<why>)
```

`[report-flagged]` names the unproven link and its test. A high row needs a second reader ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, do that pass last and mark it `self-verified`.
