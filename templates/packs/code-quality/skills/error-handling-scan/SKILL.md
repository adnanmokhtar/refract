---
name: error-handling-scan
description: "Use when asked whether code hides errors, or after a failure nobody saw: empty handlers, failures returned as success, unchecked statuses, unawaited async work, catch-alls, lost causes, locks and flags left set. Each hit proved by making the dependency fail."
kind: skill
pack: code-quality
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: error-handling-scan

A hidden failure works in every happy-path test and leaves wrong state behind the first time something breaks. Fixing it changes behaviour on purpose.

## Run it

`bash <this folder>/scripts/error-handling-scan.sh <root>` prints groups of `file:line`; group **N** feeds class **§N**, group 0 is context (who already logs or maps errors). `NOT-RUN` and `FAILED` lines mean nobody looked: the class is `partial` or `blocked`, never clean. A line is where the handler or call starts: read down from it.

About 60 files or fewer: read every file instead and put each class's question to it. No shell: search `catch`, `except`, `rescue`, `err != nil`, `.catch(`, `.then(`, `forEach(async`, `void `, `fetch(`, `finally`, `lock`, `acquire`.

Three things no search sees: a call to an async function with no `await` (open the callee, or run the type-aware lint rule); a handler deeper than two braces; a shared wrapper (`safe(fn)`, `tryOr`) that hides the failure for all its callers (one finding, N callers).

The rule ids and commands of the project's own tools: open only the file of a stack you found (NestJS: ts; Django: python). `references/ts.md`, `references/python.md`, `references/go.md`, `references/jvm.md`, `references/dotnet.md`, `references/ruby.md`, `references/php.md`, `references/rust.md`. A rule already at error in CI owns its hits.

## When it is a finding

All four: a **named** failure can happen there; the caller cannot tell (nothing rethrows, answers an error, retries, undoes, or degrades where someone sees it); a route, job, consumer, command or screen reaches it; nothing below makes it safe.

## The classes

### 1. The error is dropped
Empty, comment-only or log-only handler; `if err != nil { }`; `rescue nil`. List every error the `try` can raise, bugs included. Does the caller learn of each? Is anything half-written? A webhook answered 200 after a failed write is never sent again. HIGH on a write, a transfer or an acknowledgement; MEDIUM on a read; LOW on telemetry.

### 2. A failure becomes a success-shaped value
`[]`, `null`, `false`, `{}`, `ok: true`, a 2xx. Who reads the value, and what do they decide: a write, a charge, "no orders" shown to a user? HIGH when it decides a write, money or what a user is told; else MEDIUM. A permission check that answers "allowed" on failure is security's.

### 3. A failure signal nobody reads
A discarded error return, an exit code, an HTTP status. `fetch`, `requests`, `httpx` and Go's client do not fail on a 500, so its body is taken as data. Is the status checked in a shared client? HIGH on a write or payment; MEDIUM on a read.

```
BAD:   const body = await (await fetch(url)).json();
GOOD:  if (!res.ok) throw new HttpError(res.status, await res.text());
```

### 4. An async failure nobody observes
No `await` and no `.catch`; `forEach(async`; `void work()`; a task with no reference kept; `async void`. Who sees the rejection? Does the reply or the acknowledgement claim it finished? On Node 15 and later one unhandled rejection ends the process, unless a process handler turns it into silence. BLOCKER when the lost work is money or a saved write reported as done; HIGH on a server; MEDIUM on a screen.

### 5. Catch-everything around a business step
`except Exception`, `catch (Throwable)`, a bare `except:`. Does a bug (`TypeError`, `KeyError`, null pointer) or a cancellation come out as a business answer? In JavaScript every catch is one: ask whether bugs leave it. MEDIUM; HIGH when it swallows an interrupt or cancellation.

### 6. The cause or the outcome rewritten
A new error without the old one; `%v` for `%w`; `raise` without `from`; an error matched by its text; `return` in `finally`; a swallowed interrupt; the wrong status. For the last, follow each error class through the mapper to the status it really gets: a class the mapper does not know answers 500 where the contract says 400 or 422. Does a retry, a caller or an operator need what was lost? MEDIUM; HIGH when `finally` replaces a failure or an interrupt is lost.

### 7. Paired state the error path skips
Lock, busy flag, counter, written file. Walk every exit: return, throw, `break`, cancel, timeout. Is the release in `finally`, `defer`, `with` or `using`? For a written file, is the close error returned? HIGH for a lock or a lost close error; MEDIUM for a stuck flag.

## What makes it safe

- The failure reaches a global filter or error screen that logs and maps it.
- A declared degrade: logged or counted, and written down as the behaviour. Not on an audit trail: a silent gap there is the finding.
- Parse-or-default where the default is the spec; reading an error's own body with tolerance; cleanup after the work already ended.
- Work started on purpose with its own `.catch` that reports; promises gathered by `Promise.all`; a rejection handled by the second argument of `then`.
- A comment gives a reason **and** the code shows it is true.

Settled cases: [`precedents/code-quality.md`](../../../../snippets/precedents/code-quality.md) § 14 to § 25, § 47, § 48.

## Prove it

Fake the port the code calls (client, repository, queue), never the code itself. Make it throw, reject, time out or answer 500; drive the real entry point; assert what the caller must see. The test fails before the fix, and passes in the happy case ([`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Code quality, V74 to V79). No harness: **Unconfirmed**, with that test written out. The fix surfaces the failure (pass it on, retry with a limit, undo, or degrade visibly) with the project's own error type. Never a wider catch, and never a test that pins today's silence.

Many hits: close a folder no image, job or route runs with one read; group by handler shape and fallback value; read writes, money, permission and webhooks first; the rest is `Live, unreviewed (k groups / n hits)` with the command that continues.

## Not this skill

Timeouts, retries, breakers: `@resilience-reviewer`. Unreleased connections, writes with no transaction: `connection-config-scan`, `transaction-scan`. Leaks that cost only memory: `memory-growth-scan`. Secrets in errors: `data-exposure-scan`. Log quality: `log-signal-scan`. A silenced lint rule: `suppression-scan`. Owner not installed: report it here, tagged `<domain>-class (owner pack not installed)`.

## Output

```
src/webhooks/payments.ts:41  HIGH  §1 dropped  comment-only catch, then 200
  reached by POST /webhooks/payments · save rejects: expected 503, got 200 (test fails) · fix: log with the event id, answer 503
Verification: 41 candidates, 3 findings, 1 unconfirmed, 22 hardening, 15 refuted
Class coverage: §1 checked (60 hits, 1 finding) · §4 partial (no type-aware rule) · §5 N/A · … all seven, every run
```

Every finding names the line, the failure, who reaches it, what the caller sees, the proof and the fix. A hit is not a finding. A HIGH row stands only after a second pass that did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); run alone, do that pass yourself and mark it `self-verified`. Never print "no swallowed errors" without the class coverage line.
