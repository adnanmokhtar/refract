---
description: "Use when asked to audit, review or check a public, partner or external API before release, a new version or handing out keys. Finds fields that leak, changes that break callers, unsafe keys, lists with no limit, duplicate creates, mixed errors and routes missing from the OpenAPI file. Read-only."
allowed-tools: [Read, Grep, Glob, Bash]
---

# /audit-api-contract [<path | version>]

Find what would leak to a caller, break a caller, or surprise a caller. It reads code and the spec; it does not call the live API, issue keys or edit anything.

## How to run

1. **Scope.** List every route reachable from outside, from the router itself, with method, version and handler. Say which are internal and what keeps them so (a guard, a network rule), with the line. A route nobody can place counts as public. Print the count.
2. **Read every handler whole, with its schema, mapper, guard and use-case.** Read freely first: write down everything wrong, in your own words, before the questions. Also read whole: the key store with issue, check, rotate and revoke; the error filter; the idempotency store; the spec; the CI step that compares it.
3. **Put each question to every route.** A shared layer clears a route only when you saw it applied to that route: note the ones that go round it.
4. **Compare with the last release** (`git diff <last tag>` on schemas, mappers and spec): each difference is additive or breaking.
5. **Refute.** Reopen the lines; try to clear the finding with a global guard, serializer or filter. Drop only with the quote that clears it.
6. **Print everything**, then ask once more: what would hurt a caller and fits no question?

## The questions

**!** blocker. *Safe* is what clears it.

**What goes out**
- **!** O1 Is a stored record sent whole: returned entity, spread, `toJSON`, a relation loaded with it? *Safe:* a mapper naming fields.
- **!** O2 Do personal, cost or internal fields go to a key without the scope? Look in nested objects, lists, errors and exports.
- O3 Do ids show row counts, or do errors show SQL, stack traces or hosts?

**Who may ask**
- **!** W1 Is each object, in the path, body or filter, checked against the caller's account? *Safe:* the account is in the query.
- **!** W2 Is any route without a key check or a scope? Does a read scope reach a write?
- **!** W3 Are secrets stored readable, logged, or accepted in the URL?
- W4 Can a key be revoked at once, caches included? Does it expire? During rotation do both keys really work?

**What comes in**
- **!** I1 Can the body set a field it should not (`role`, `status`, `accountId`, price)?
- I2 Are query, path and headers validated? Are unknown fields treated the same everywhere?
- **!** I3 Can a repeated or simultaneous create make two? *Safe:* the key is reserved under a unique index first. Is a changed body refused?

**Lists and load**
- **!** L1 Is any list, nested list or `include` without a maximum? Is `limit=100000` cut, and a negative one refused?
- L2 Is the order total (a unique last column), so pages neither skip nor repeat? Is a broken cursor a 400?
- L3 Is there a limit per key, heavier for costly routes, answered with 429 and `Retry-After`?

**The promise**
- **!** P1 Does a live version change in a breaking way: removed, renamed, retyped, stricter, other codes, other default or order, a new value in a closed list?
- P2 Is a version ending without headers, a date, or knowing who still calls?
- P3 Do errors differ in shape or status between routes, framework errors included (404, 413, malformed JSON)? Is a failure a 200?
- P4 Is each route in the spec, each spec path a route, and each field the same type and nullability as the mapper sends? Does CI fail on a difference?
- P5 Are times in UTC with an offset, and money in minor units with a currency?

## Report

```
## Public API audit: <NO-GO | GO-UNVERIFIED (n) | GO>   scope=<…>   public routes=<n>   handlers read=<n>/<n>
<METHOD path>  version  mapper  owner check  scope  page max  idempotency  limit  in spec    ← one row per route
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <class | other>  <what a caller gets or loses, with a real request>. Fix: <in the project's own helper>
Unconfirmed: <path:line> · <what would settle it>
Looked, nothing found: <classes>   Not checked: <class> · <why>
## What to do next
```

NO-GO with any blocker. Every confirmed finding has its own line, low ones too, worst first, each complete by itself: the same fault on five routes names all five. A route's `no` in the table needs a finding.
