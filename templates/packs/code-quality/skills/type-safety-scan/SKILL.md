---
name: type-safety-scan
description: "Finds where types lie, or a null crash the types said could not happen: outside values cast with no check, non-null assertions that can miss, strictness off, any on public functions. Not for a route with no validation at all (@api-security-reviewer)."
kind: skill
pack: code-quality
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: type-safety-scan

The checker vouches only for values it watched being built. A body, a queue message, a setting or a cache entry from last week's release has whatever shape its sender gave it, and a cast tells the checker to stop asking.

About 60 files or fewer: read every file and put each class to it. Larger: `bash <this skill's base directory>/scripts/type-safety-scan.sh <root>`. Group **N** feeds **§N**; group 0 is the checker's settings and the files that import a validator. `NOT-RUN` and `FAILED` were not searched: the class is `partial` or `blocked`, never clean.

No search sees:
- A generic helper hides every cast: `get<T>(path)` returning `(await res.json()) as T` shows once and casts every reply. One finding, N callers.
- `res.json()` is already `any`: assigning it to a typed variable needs no `as`.
- A cache or queue crosses releases: it holds the old type's shape until the entry expires.

The stack's own checker, installed tools only (absent `NOT-RUN`, errors `blocked`): `references/ts.md`, `references/python.md`, `references/go.md`, `references/jvm.md`, `references/dotnet.md`, `references/ruby.md`, `references/php.md`, `references/rust.md` (NestJS: ts; Django: python). A rule at error in CI owns its hits.

**A finding needs all four:** the value can be wrong at run time (from outside, or a lookup that can miss); nothing checks it on **every** path before this line (open the validator, do not assume it); a real entry point reaches it; a wrong value does damage: a crash on a request, a wrong write, a wrong figure shown as fact.

## Classes (the number is the §)

1. **An outside value cast with no check.** Which version of which program built it? What does a missing field do: a crash three calls deeper, `undefined` in a column, a wrong amount sent on? A signed webhook proves the sender, not the shape. HIGH when it is written, charged or passed on; MEDIUM when a wrong shape only fails the request.
2. **A non-null assertion on a value that can be missing:** `!`, `unwrap()`, `assert x is not None` (gone under `python -O`), Go `v.(T)` with no `ok`. HIGH when input, a nullable column or a lookup can miss on a request; MEDIUM for a setting read at start-up; LOW after a bound the compiler cannot see.
3. **Strictness switched off.** Which files does nobody check? Turn it on in a scratch config: each reachable line it prints is a §1 or §2 candidate. `strictPropertyInitialization: false` alone is common with decorator-built entities: only a field read unset counts. MEDIUM; HIGH when the strict run shows an error at a line users reach.
4. **An escape on a whole value or API:** `any`, `interface{}`, `dynamic` or a raw type on an exported function; a double cast. A caller can pass a shape that compiles and fails: §1. Otherwise a finding on a diff when the count on changed files grew; on a whole repo, one Hardening line with the count.

**Safe:** a validator first on every path (cite the call); a check just above, with no `await` or callback between; tests and stories; a library with no types, shimmed once. More: [`precedents/code-quality.md`](../../../../snippets/precedents/code-quality.md) § 26 to § 32.

## Prove it

Feed the real entry point null, a missing field, an extra field, a wrong type, an unknown enum value, cut-off JSON; for §2, make the source miss. After the fix: a typed refusal at the edge. For §3 and §4 the checker's output, base against head, is the proof ([`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Code quality, V80 to V82). No harness: **Unconfirmed**, with that test written out. The fix checks the value where it enters; never a wider type or another cast.

Many hits: group by source and target type, webhooks, queues, caches and storage first; the rest is `Live, unreviewed (k groups / n hits)`.

An unread HTTP status in front of a cast is also `error-handling-scan` §3: one site, credit both. A column that should be NOT NULL goes to `schema-integrity-scan`, a contract broken between services to `event-contract-scan`. Owner not installed: report it here, tagged `<domain>-class (owner pack not installed)`.

## Output

```
src/invoices/paid.consumer.ts:64  HIGH  §1 unchecked cast  event.payload as { amount: number }
  queued v1 events carry no amount · books NaN (test fails) · fix: InvoicePaid.parse, dead-letter on failure
Verification: 27 candidates, 2 findings, 1 unconfirmed, 19 hardening, 5 refuted
Class coverage: §1 checked (61 hits, 2 findings) · §2 checked (…) · §3 checked (strict on) · §4 checked (…)
```

All four classes, every run. A HIGH row needs a second pass that did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, do it last and mark it `self-verified`.
