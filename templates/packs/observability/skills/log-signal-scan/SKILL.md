---
name: log-signal-scan
description: "Use when asked to check logging or why an error left no useful log line: silent fallbacks, lost stacks, wrong levels, unstructured output, lines with no request or trace id."
kind: skill
pack: observability
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: log-signal-scan

Find the log lines that will not help on-call: the failure that writes nothing, the error logged without its stack, the
line nobody can filter or join to its request. Read-only.

## Run it

`bash <this skill's folder>/scripts/log-signal-scan.sh [root ...]` from the repository root. It prints hits under one heading per class
(the number is the class below) and then the classes with no hit. Group 0 is context: read the logger setup in `0b` and the
error filters in `0c` first, they settle whole groups. A `NOT-RUN` line means that class was not looked at.

Without Bash, or on about 40 files or fewer: read every file whole and put each class's question to it. On a larger tree search
each class's words, starting from the routes, consumers, jobs and workers. Open `references/<stack>.md` for the stack you found:
[node](references/node.md), [python](references/python.md), [go](references/go.md), [jvm](references/jvm.md),
[dotnet](references/dotnet.md), [ruby and php](references/ruby-php.md).

## A hit is a finding when all four hold

1. A production process reaches the line. A one-off CLI does not count; a script that a cron or a container runs does.
2. The failure or request really happens there. A parse that falls back to a default by design is not a failure.
3. Nothing already fixes the line: an `error` serializer, a filter that logs the cause, a `mixin` or context store that stamps
   an id on every line, a trace bridge, the Java agent.
4. The written line shows the loss, or two places in the code prove it: the config production loads, and the call it breaks.

Read a wrapper once: a fault in a logger wrapper or a job base class is one finding with many sites.

## The classes

**§1 A handled failure nobody can see** (medium; high on payment, auth and consumer paths). A `catch`, `.catch(() => x)`,
`suppress(...)` or `if err != nil` returns a fallback. Would on-call see how often, by a log at warn or above, a counter or a span
event? A debug line is invisible. Safe: cleanup on shutdown, parse-or-default. If the caller takes the fallback for success, it is
a swallowed error (code-quality `error-handling-scan`).

**§2 The error or its stack is lost** (medium; high when it is the path's only signal). Look for the message alone (`err.message`,
`String(e)`, `str(e)`, `err.Error()`, `e.getMessage()`), an error passed where the logger ignores it (pino `error('msg', err)`),
`{ error: err }` with no `error` serializer, winston with no `format.errors`, Python `log.error` in an `except` with no
`exc_info`. Safe: `{ err }`, `error(err, msg)`, Nest `error(msg, err.stack)`, `logger.exception`, `zap.Error(err)`, SLF4J with the
throwable last, a rethrow with `cause` to a filter that logs the cause.

**§3 Unstructured or stdout logging in production** (low; medium when request data is in the text). `console.log`, `print`, data
interpolated into the message, a Nest app that never hands its logger over (`useLogger`, `bufferLogs`), pretty printing in the
production image. Safe: a CLI, a line before the logger exists, a branch that only runs in development.

**§4 Wrong level** (medium). A 404 or a validation failure at error, a 5xx or a caught failure at info, one error logged at two layers,
debug in the config production loads, a request logger with no level map (`customLogLevel`), so a 500 is info. Right: 4xx at warn or
below, 5xx at error, a recovered failure at warn, one line per error.

**§5 Too much** (low to medium). A log call inside a loop over data, a whole payload or response in a line, probe requests logged at
full rate (no `autoLogging.ignore`; this row is owned here, not by `metric-hygiene-scan`). Safe: a loop bounded by a constant, an audit stream with its own sink.

**§6 No request id, or one that collides** (medium; high across services). Is an incoming id honoured, and is a new one unique
across replicas? The pino-http and Fastify defaults (`req-1`, `req-2`) count per process, so two replicas share ids.

**§7 A line with no context** (medium). Jobs, consumers, cron and detached work: does the payload carry the id, and does something
restore it? Go `slog.Info` where `InfoContext` is needed; an MDC never cleared; structlog without `merge_contextvars`.

**§8 Trace ids missing from logs, or renamed** (medium). Tracing is on and no log bridge is wired, or the field's name differs
from the one the log store joins on. Safe: the shipper and the dashboards read the same name.

## Not graded here

A secret or personal data in a log, and log injection: security `data-exposure-scan` § 6, `injection-scan` § 10. Lines lost at
exit: `trace-propagation-scan` §5. Errors that never reach the tracker: `error-tracking-scan`. "Too noisy" with no byte count is
`NO-DATA`. List such hits as routed, with the owner; never offer hashing an id as redaction.

## Prove it

Capture what the logger writes, never what it was called with. Drive the failure through the real entry point (inject a request, run
the job, make the dependency throw), parse the line, assert the one field the finding names. It fails before the fix. §1: a log at warn
or above, or a counter +1. §2: type and stack. §3: two calls give one template. §4: drive a 404, a validation error and a 500. §5: 100
probe hits give 0 lines. §6 to §8: two requests and the job they start, each line with its own id. Recipes: search `V189` to `V193` in
[`proof-oracles.md`](../../../../snippets/proof-oracles.md). With no run, the finding stays *unconfirmed* with that test named.

A fix counts when every shape in the group passes, the scan is quiet on the line, and redaction still works. Never a lint
suppression, a second log of the same error, or a deleted test.

## Output

One line per finding, then one line per class, all eight, so that "none" and "not looked at" never read the same:

```
src/pay/capture.ts:23 [report-with-fix] high §2: error('capture failed', err) on pino drops err, so a failed capture has no stack.
  Fix: error({ err }, 'capture failed'). Proof: V189, fails today.
Class coverage: §1 checked (3 hits, 1 finding) · §2 checked (4, 1) · §3 checked (0) · §7 N/A (no jobs) · §8 not run (<why>)
```

`[report-with-fix]`: the path, the call and a failing capture are all shown. `[report-flagged]`: one link is unproven, and the line
names it. A high finding is confirmed only by a reader who did not find it
([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, take a second pass and mark it `self-verified`.
