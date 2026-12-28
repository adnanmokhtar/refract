---
name: error-handling-scan
description: "Finds code that hides errors: empty handlers, failures returned as success, unchecked statuses, unawaited async work, catch-alls, lost causes, locks and flags left set. Each hit proved by making the dependency fail. Not for timeouts and retries (@resilience-reviewer)."
kind: skill
pack: code-quality
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: error-handling-scan

A hidden failure passes every happy-path test and leaves wrong state the first time something breaks.

About 60 files or fewer: read every file and put each class to it. Larger: `bash <this skill's base directory>/scripts/error-handling-scan.sh <root>`. Group **N** feeds **§N**; group 0 is who already logs or maps errors. A line is where the handler or call starts: read down from it. `NOT-RUN` and `FAILED` were not searched: the class is `partial` or `blocked`, never clean.

No search sees: an async function called with no `await` (open the callee, or run the type-aware lint rule); a handler deeper than two braces; a shared wrapper (`safe(fn)`, `tryOr`) that hides the failure for all its callers (one finding, N callers).

The stack's own rules, installed tools only (absent `NOT-RUN`, errors `blocked`): `references/ts.md`, `references/python.md`, `references/go.md`, `references/jvm.md`, `references/dotnet.md`, `references/ruby.md`, `references/php.md`, `references/rust.md` (NestJS: ts; Django: python). A rule already at error in CI owns its hits.

**A finding needs all four:** a **named** failure can happen there; the caller cannot tell; a route, job, consumer, command or screen reaches it; nothing under "Safe" applies.

## Classes (the number is the §)

1. **The error is dropped:** empty, comment-only or log-only handler. A webhook answered 200 after a failed write is never sent again. HIGH on a write, a transfer or an acknowledgement; MEDIUM on a read; LOW on telemetry.
2. **A failure becomes a success-shaped value:** `[]`, `null`, `false`, `ok: true`, a 2xx. Who reads it, and what do they decide: a write, a charge, "no orders" shown to a user? HIGH then; else MEDIUM. A permission check that answers "allowed" on failure is security's.
3. **A failure signal nobody reads:** an error return, an exit code, an HTTP status. `fetch`, `requests`, `httpx` and Go's client do not fail on a 500, so its body is taken as data; a shared client may check it. HIGH on a write or payment; MEDIUM on a read.
4. **An async failure nobody observes:** `forEach(async`, `void work()`, a task with no reference kept, `async void`. Does the reply or the acknowledgement claim it finished? From Node 15 one unhandled rejection ends the process, unless a process handler turns it into silence. BLOCKER when the lost work is money or a saved write reported as done; HIGH on a server; MEDIUM on a screen.
5. **Catch-everything around a business step.** Does a bug (`TypeError`, null pointer) or a cancellation come out as a business answer? In JavaScript every catch is one: ask whether bugs leave it. MEDIUM; HIGH when it swallows an interrupt or cancellation.
6. **The cause or the outcome rewritten:** `%v` for `%w`, `raise` without `from`, an error matched by its text, `return` in `finally`, the wrong status. **Follow each error class through the mapper to the status it really gets:** one the mapper does not know answers 500 where the contract says 400. MEDIUM; HIGH when `finally` replaces a failure or an interrupt is lost.
7. **Paired state the error path skips:** lock, busy flag, counter, written file. Walk every exit: return, throw, `break`, cancel, timeout. For a written file, is the **close** error returned? HIGH for a lock or a lost close error; MEDIUM for a stuck flag.

**Safe:** it reaches a global filter that maps it to an error; a declared degrade, logged and written down (never on an audit trail); a default that is the spec; cleanup after the work ended; the second argument of `then`. More: [`precedents/code-quality.md`](../../../../snippets/precedents/code-quality.md) § 14 to § 25, § 47, § 48.

## Prove it

Fake the port the code calls, never the code itself; make it throw, time out or answer 500; assert what the caller of the real entry point sees ([`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Code quality, V74 to V79). No harness: **Unconfirmed**, with that test written out. Never fix with a wider catch, never pin today's silence with a test.

Many hits: group by handler shape, writes, money, permission and webhooks first; the rest is `Live, unreviewed (k groups / n hits)`.

Unreleased connections go to `connection-config-scan`, leaks that cost only memory to `memory-growth-scan`, secrets in errors to `data-exposure-scan`. Owner not installed: report it here, tagged `<domain>-class (owner pack not installed)`.

## Output

```
src/webhooks/payments.ts:41  HIGH  §1 dropped  comment-only catch, then 200
  reached by POST /webhooks/payments · save rejects: expected 503, got 200 (test fails) · fix: log with the event id, answer 503
Verification: 41 candidates, 3 findings, 1 unconfirmed, 22 hardening, 15 refuted
Class coverage: §1 checked (60 hits, 1 finding) · §4 partial (no type-aware rule) · §5 N/A · … all seven
```

A HIGH row needs a second pass that did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, do it last and mark it `self-verified`.
