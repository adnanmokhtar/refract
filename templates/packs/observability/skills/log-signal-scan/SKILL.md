---
name: log-signal-scan
description: "Checks logging, or why an error left no useful log line: silent fallbacks, lost stacks, wrong levels, unstructured output, lines with no request or trace id. Not secrets or personal data in logs (data-exposure-scan)."
kind: skill
pack: observability
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: log-signal-scan

Find the failure that writes nothing, the error logged without its stack, the line nobody can filter or join to its request. Read-only.

**About 40 files or fewer: read every file whole and put each class to it.** Larger: `bash <this skill's folder>/scripts/log-signal-scan.sh [root ...]` from the repository root; the group number is the class, group 0 is context. `NOT-RUN` was not looked at.

**First** the logger setup (`0b`) and the error filters (`0c`): a serializer, a filter that logs the cause, a context store or a trace bridge settles whole groups. Then the file of the stack found: [node](references/node.md), [python](references/python.md), [go](references/go.md), [jvm](references/jvm.md), [dotnet](references/dotnet.md), [ruby and php](references/ruby-php.md).

A one-off CLI does not count; a script a cron or a container runs does. A fault in a wrapper or job base class is one finding with many sites.

## Classes (the number is the §)

1. **A handled failure nobody can see** (medium; high on payment, auth and consumer paths). A fallback is returned: would on-call see **how often**? A debug line is invisible. A caller that takes the fallback for success is a swallowed error (code-quality `error-handling-scan`).
2. **The error or its stack is lost** (medium; high when it is the path's only signal). **This** logger's argument order decides: pino and Nest drop the error in `error('msg', err)`; `{ error: err }` with no `error` serializer prints `{}`; winston needs `format.errors`; Python `log.error` in an `except` needs `exc_info`. Every logger: `ai/patterns/structured-logging.md`.
3. **Unstructured or stdout logging in production** (low; medium when request data is in the text). Also a Nest app that never hands its logger over (`useLogger`, `bufferLogs`), pretty printing in the production image.
4. **Wrong level** (medium). A request logger with no level map (`customLogLevel`) writes a 500 at info; one error logged at two layers; debug in the config production loads.
5. **Too much** (low to medium): a call per item, a whole payload, probe requests at full rate (owned here, not by `metric-hygiene-scan`).
6. **No request id, or one that collides** (medium; high across services). The pino-http and Fastify defaults (`req-1`, `req-2`) count per process, so two replicas share ids.
7. **A line with no context** (medium). Does the job's payload carry the id, and does something restore it? Go `slog.Info` where `InfoContext` is needed; an MDC never cleared; structlog without `merge_contextvars`.
8. **Trace ids missing from logs, or renamed** (medium): no log bridge, or another field name than the log store joins on.

Routed, not graded: a secret or personal data in a log, log injection → security `data-exposure-scan` § 6, `injection-scan` § 10; lines lost at exit → `trace-propagation-scan` §5; errors missing from the tracker → `error-tracking-scan`. "Too noisy" with no byte count is `NO-DATA`. Never offer hashing an id as redaction.

## Prove it

`V189` to `V193` in [`proof-oracles.md`](../../../../snippets/proof-oracles.md): capture what the logger **writes**, never what it was called with, through the real entry point. Not run → *unconfirmed*, with that test named. A fix keeps redaction working and is never a lint suppression or a second log of the same error.

## Output

One line per finding, one per class, all eight, so "none" and "not looked at" never read the same:

```
src/pay/capture.ts:23 [report-with-fix] high §2: error('capture failed', err) on pino drops err, so a failed capture has no stack.
  Fix: error({ err }, 'capture failed'). Proof: V189, fails today.
Class coverage: §1 checked (3 hits, 1 finding) · §2 checked (4, 1) · §3 checked (0) · §7 N/A (no jobs) · §8 not run (<why>)
```

`[report-flagged]` names the unproven link. A high row needs a second reader ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, do that pass last and mark it `self-verified`.
