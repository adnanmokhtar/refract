---
name: trace-propagation-scan
description: "Use when asked to check tracing or why a trace is broken, empty or missing its errors: context lost across async work, queues and calls, late SDK start, unended spans, unsafe sampling."
kind: skill
pack: observability
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: trace-propagation-scan

Find where a trace splits, never starts, or drops the errors people need. Such spans still export, so dashboards stay green.
The SDK defaults are safe (`parentbased_always_on`, `tracecontext,baggage`), so most faults are a safe default overridden or a hop
the default cannot see. Read-only.

## Run it

`bash <this skill's folder>/scripts/trace-propagation-scan.sh [root]` from the repository root: hits under one heading per class (the
number is the class below), then the classes with no hit. `NOT-RUN` means that class was not looked at. Without Bash, or on about 40
files or fewer: read every file whole and put each class's question to it.

**Gate.** Headings `0a` and `0b` say whether the repository traces at all: a tracer dependency, an agent or wrapper in the start command,
an exporter endpoint, or a tracker with a `traces*` key. None: print `N/A (no tracing SDK)` for every class except the flush half of §5
and the requirement half of §10.

`0c` is the process map: every process and the command that starts it. Follow each queue consumer in `2b` back to whoever enqueues
for it: helpers hide producers from a search. Open `references/<stack>.md` for the stack found: [node](references/node.md),
[python](references/python.md), [go](references/go.md), [jvm](references/jvm.md), [dotnet](references/dotnet.md).

## A hit is a finding when all four hold

1. A production process crosses the hop. Health routes left out of tracing are correct; so is a true root, such as a cron tick.
2. Nothing already carries the context: auto-instrumentation for this client at this version, the Java agent, a wrapper that injects.
3. The installed version behaves this way. Read it from the lockfile.
4. An exporter test shows it, or two places prove it: the config production loads and the code that depends on it.

Fifty calls through one queue or HTTP wrapper are one finding.

## The classes

**§1 Context lost inside the process** (medium; high on payment, auth, consumer paths). Work a request started runs on a fresh
`context.Background()`, a thread pool, an executor, a suppressed flow, or a module-level timer that drains a buffer. Safe:
`context.WithoutCancel(ctx)`, `copy_context()`, `Context.taskWrapping`, .NET `Task.Run`, `asyncio.to_thread`.

**§2 Context lost across a queue** (high). For each producer and its consumer: is the context put in the message and restored, on
both sides, in processes that load the SDK? Setting it on the queue but not the worker still splits the trace. Safe: a span link in
a batch consumer.

**§3 An outbound call or query with no client span** (medium; high across services). A client that is not instrumented, a
hand-picked instrumentation list that leaves out a client in use, or a header allow-list that drops `traceparent` after a manual
inject. Safe: an allow-list above an instrumented transport, which adds the header later.

**§4 A span never ended, or its error not recorded** (medium; high for a request or consumer root). `end()` on every exit: return,
throw, early return. A catch that owns a span records the exception and sets ERROR. Safe: Python `start_as_current_span`,
`defer span.End()`, `finally`.

**§5 The SDK starts late, in the wrong process, or is not flushed** (high; flush medium). The framework is imported before the
tracing file; a worker or cron never loads it; an ESM package has no loader hook; a provider is built before a pre-fork server forks.
Flush: no `shutdown()` on SIGTERM, or an exit right after a log or span. Raise to blocker when a runbook tells on-call to open the
trace and no span exists. Safe: a preload in the start command, a CLI.

**§6 Propagators or names that do not match** (medium). Make a table per service from the config production loads: propagators, service
name. Two services on one call path share a propagator; no name is missing (`unknown_service`) or used twice.

**§7 A span named from data** (medium). An id, email or raw path in the name makes unlimited names. Also a boundary span (publish,
consume, outbound) with no `kind`. Safe: a route template, a closed set, an id in an attribute.

**§8 Old attribute names** (medium). Code writes, or a dashboard or rule reads, `http.method`, `http.url`, `http.status_code`,
`db.statement`, `deployment.environment`, while the installed version emits the new ones: the panel is empty. Safe: a declared
`OTEL_SEMCONV_STABILITY_OPT_IN` window.

**§9 Sampling without a parent, or everything sampled** (medium; low for cost). A ratio sampler not wrapped in ParentBased cuts traces
in half. Always-on or rate 1.0 in the file production loads, with no stated budget. Safe: a `tracesSampler` by route, a development file.

**§10 Errors promised but not kept; services that sample differently** (medium). A document says every error is traced, and only a head
ratio exists with no tail policy on errors and no tracker that captures them. Two services on one call path with different ratios. A
sampler placed before `spanmetrics` or `servicegraph`, so the counts are wrong.

## Not graded here

Trace ids in logs: `log-signal-scan` §8. The rest of the collector: `telemetry-config-scan`. Personal data in a span: security
`data-exposure-scan` § 6. A swallowed error: code-quality `error-handling-scan`. No tracing at all: `/add-tracing`.

## Prove it

An in-memory exporter in the test harness the repository has, with the bootstrap file production uses. Drive the real entry across the
hop: request, enqueue, consume on a real broker (a mocked queue proves nothing about headers); request, call, a local server that records
`traceparent`. Assert one trace id, each child's parent or link, every span ended, ERROR with an `exception` event on the failing path,
names from a closed set. §5: start the real command against a local collector, serve one request, send SIGTERM. §9: print the resolved
sampler. §10: send N errors and count what is kept. It fails before the fix. Recipes: search `V194` to `V197` in
[`proof-oracles.md`](../../../../snippets/proof-oracles.md). A start command that is not in the repository leaves §5 *unconfirmed*.

## Output

The gate, one line per finding, one line per class, all ten:

```
gate: open (api/package.json:11 sdk-node 0.206)
api/src/main.ts:3 [report-with-fix] high §5: './tracing' is imported after @nestjs/core and the start command has no --require, so requests have no server span.
  Fix: CMD ["node","--require","./dist/tracing.js","dist/main.js"]. Proof: V196, 0 server spans today.
Class coverage: §1 checked (5 hits, 1 finding) · §2 checked (7, 1) · §9 checked (10, 0; 3 development files) · §10 not run (<why>)
```

`[report-flagged]`: one link is unproven, and the line names it and its test. A high finding is confirmed only by a reader who did not
find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, take a second pass and mark it `self-verified`.
