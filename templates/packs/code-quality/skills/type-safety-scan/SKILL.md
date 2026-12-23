---
name: type-safety-scan
description: "Use when asked where types lie, or after a null or undefined crash the types said could not happen: outside values cast with no check, non-null assertions that can miss, strictness off, any on public functions. Proved by a malformed value or the checker's own output."
kind: skill
pack: code-quality
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: type-safety-scan

The checker vouches only for values it watched being built. A body, a queue message, a cache entry from last week's release or a setting has whatever shape its sender gave it, and a cast tells the checker to stop asking.

## Run it

`bash <this folder>/scripts/type-safety-scan.sh <root>` prints groups of `file:line`; group **N** feeds class **§N**, group 0 is context (checker settings, files that import a validator). A `NOT-RUN` or `FAILED` line means nobody looked: `partial` or `blocked`, never clean.

About 60 files or fewer: read every file and put each class's question to it. No shell: search ` as `, `JSON.parse`, `.json()`, `json.loads`, `cast(`, `!.`, `!;`, `!!`, `.unwrap()`, `.get(`, `: any`, `Any`, `interface{}`, `dynamic`, `strict`, `nocheck`.

Three things no search sees:
- A generic helper hides every cast: `get<T>(path)` returning `(await res.json()) as T` shows once and casts every reply. One finding, N callers.
- `res.json()` is already `any`: assigning it to a typed variable needs no `as`.
- A cache or queue crosses releases: it holds the old type's shape until the entry expires.

The rule ids and commands of the project's own checker: open only the file of a stack you found (NestJS: ts; Django: python). `references/ts.md`, `references/python.md`, `references/go.md`, `references/jvm.md`, `references/dotnet.md`, `references/ruby.md`, `references/php.md`, `references/rust.md`. A rule at error in CI owns its hits.

## When it is a finding

All four: the value can be wrong at run time (it came from outside, or from a lookup that can miss); nothing checks it on **every** path before this line (open the validator, do not assume it); a real entry point reaches it; a wrong value does damage: a crash on a request, a wrong write, a wrong figure shown as fact.

## The classes

### 1. An outside value cast with no check
Where was it built, and by which version of which program? What does a missing field do here: a crash three calls deeper, `undefined` in a column, a wrong amount sent on? A signed webhook proves the sender, not the shape. HIGH when it is written, charged or passed on; MEDIUM when a wrong shape only fails the request.

```
BAD:   const event = JSON.parse(raw) as PaymentEvent;
GOOD:  const event = PaymentEvent.parse(JSON.parse(raw));   // a typed refusal at the edge
```

### 2. A non-null assertion on a value that can be missing
`!`, `!!`, `unwrap()`, `assert x is not None` (gone under `python -O`), Go `v.(T)` with no `ok`. The source: a lookup, an optional relation, a nullable column, an unset setting, the first item of a list? HIGH when input, a nullable column or a lookup can miss on a request; MEDIUM for a setting read at start-up; LOW after a bound the compiler cannot see.

### 3. Strictness switched off
A strict flag false, a module or file opted out, a lowered level. Which files does nobody check? Turn it on in a scratch config: what that prints is the size, and each reachable line is a §1 or §2 candidate. `strictPropertyInitialization: false` alone is common with decorator-built entities: report it only when a field is read unset. MEDIUM; HIGH when the strict run shows an error at a line users reach.

### 4. An escape on a whole value or API
`any`, `Any`, `interface{}`, `dynamic`, `mixed` or a raw type on an exported function; a double cast. Can a caller pass a shape that compiles and fails? Then it is §1. Otherwise: on a diff, a finding when the count on changed files grew; on a whole repo, one Hardening line with the count.

## What makes it safe

- A validator ran first on every path: cite the call.
- A check just above that the compiler cannot follow, with no `await` or callback between. Most `xs[i]!` after a length check.
- An "all cases handled" line (`assertNever`, `const _: never`).
- Tests, mocks and stories; a value re-typed inside the program that never came from outside; a library with no types, shimmed once.

Settled cases: [`precedents/code-quality.md`](../../../../snippets/precedents/code-quality.md) § 26 to § 32.

## Prove it

Feed the real entry point the value vector: null, missing field, extra field, wrong type, unknown enum value, cut-off JSON; for §2, make the source miss. Before the fix it crashes deep or writes the bad value; after, a typed refusal at the edge. For §3 and §4 the checker's output, base against head, is the proof ([`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Code quality, V80 to V82). No harness: **Unconfirmed**, with that test written out. The fix checks the value where it enters, with the project's own validator, or handles the miss. Never a wider type, another cast or a suppression.

Many hits: group by source and target type; read values from other systems first (webhooks, queues, caches, storage), then request fields past validation, then lookups, then indexes. The rest is `Live, unreviewed (k groups / n hits)` with the command that continues.

## Not this skill

A route with no validation at all, or fields a client must not set: `@api-security-reviewer`. A one-line suppression: `suppression-scan`. The unread HTTP status in front of a cast: `error-handling-scan` §3 (one site, credit both). A column that should be NOT NULL: `schema-integrity-scan`. A contract that broke between services: `event-contract-scan`, `api-snapshot`. Owner not installed: report it here, tagged `<domain>-class (owner pack not installed)`.

## Output

```
src/invoices/paid.consumer.ts:64  HIGH  §1 unchecked cast  event.payload as { amount: number }
  queued v1 events carry no amount · books NaN (test fails) · fix: InvoicePaid.parse, dead-letter on failure
Verification: 27 candidates, 2 findings, 1 unconfirmed, 19 hardening, 5 refuted
Class coverage: §1 checked (61 hits, 2 findings) · §2 checked (…) · §3 checked (strict on) · §4 checked (…)
```

Every finding names the line, the source of the value, the validator search, the entry point, the damage, the proof and the fix. A hit is not a finding. A HIGH row stands only after a second pass that did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); run alone, do that pass yourself and mark it `self-verified`. All four classes on every run; never "no type escapes" without that line.
