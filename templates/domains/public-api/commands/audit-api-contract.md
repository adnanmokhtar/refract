---
description: "Audits a public, partner or external API before release, a new version or handing out keys: leaking fields, changes that break callers, unsafe keys, unlimited lists, duplicate creates, routes missing from the OpenAPI file. Read-only."
allowed-tools: [Read, Grep, Glob, Bash]
---

# /audit-api-contract [<path | version>]

Finds what would leak to a caller, break a caller or surprise a caller. Reads code and the spec; does not call the live API, issue keys or edit anything.

List every route reachable from outside, from the router itself, with version and handler. Say which are internal and what keeps them so (a guard, a network rule), with the line; a route nobody can place counts as public. Read each handler with its schema, mapper, guard and use-case, then the key store, error filter, idempotency store, spec and the CI step that compares it. Compare schemas, mappers and spec with the last release (`git diff <last tag>`): each difference is additive or breaking.

Put each question to every route: a shared layer clears a route only when you saw it applied there. A finding falls only to the quoted guard, serializer or filter; in doubt it stays, as `Unconfirmed`.

**!** is a blocker.

**What goes out**
- O1 ! A stored record sent whole: returned entity, spread, `toJSON`, a relation loaded with it?
- O2 ! Personal, cost or internal fields to a key without the scope: nested objects, errors and exports too?
- O3 Ids that show row counts; errors that show SQL, stack traces or hosts?

**Who may ask**
- W1 ! Is each object, in path, body or filter, checked against the caller's account?
- W2 ! A route without key check or scope? A read scope that reaches a write?
- W3 ! Secrets stored readable, logged, or accepted in the URL?
- W4 Can a key be revoked at once, caches included? Does it expire? Do both keys really work during rotation?

**What comes in**
- I1 ! Can the body set `role`, `status`, `accountId`, a price?
- I2 Query, path and headers validated? Unknown fields treated the same everywhere?
- I3 ! Can a repeated or simultaneous create make two? Safe: the key is reserved under a unique index first. Is a changed body refused?

**Lists and load**
- L1 ! A list, nested list or `include` without a maximum? `limit=100000`, `limit=-1`?
- L2 A unique last sort column, so pages neither skip nor repeat? A broken cursor a 400?
- L3 A limit per key, heavier for costly routes, with 429 and `Retry-After`?

**The promise**
- P1 ! Does a live version change in a breaking way: removed, renamed, retyped, stricter, other codes, default or order, a new value in a closed list?
- P2 A version ending without headers, a date, or knowing who still calls?
- P3 Errors that differ between routes, framework ones included (404, 413, malformed JSON)? A failure sent as 200?
- P4 Each route in the spec, each spec path a route, types and nullability as the mapper sends? Does CI fail on a difference?
- P5 Times with an offset, money in minor units with a currency?

## Report

```
## Public API audit: <NO-GO | GO-UNVERIFIED (n) | GO>   scope=<…>   public routes=<n>   handlers read=<n>/<n>
<METHOD path>  version  mapper  owner check  scope  page max  idempotency  limit  in spec    ← one row per route
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <class | other>  <what a caller gets or loses, with a real request>. Fix: <in the project's own helper>
Unconfirmed: <path:line> · <what would settle it>
Looked, nothing found: <classes>   Not checked: <class> · <why>
## What to do next
```

NO-GO with any blocker. A line per finding, low ones too, worst first; the same fault on five routes names all five. A route's `no` in the table needs a finding.
