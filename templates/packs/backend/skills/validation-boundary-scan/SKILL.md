---
name: validation-boundary-scan
description: "Checks request validation, DTOs and schemas: values that reach the code unchecked or altered, or bad input that was accepted, changed or answered 500. Read-only. Not for who may call a route or for the error shape (edge-error-scan)."
kind: skill
pack: backend
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: validation-boundary-scan

A global validation step looks like a guarantee; it covers only what the framework hands it.

## Run

1. **Read the validation setup first**: where it is registered and every option (pipe, middleware, serializer base, mapper bean). Most rows hang on one option.
2. About 40 files or fewer, or no shell: read every file whole. Larger: `bash <this skill's folder>/scripts/validation-boundary-scan.sh <server roots>` from the repository root. `VB0` is the setup, `VB<class>` are hits (`scripts/dto-types.py` follows each Nest parameter type to its class); a failed lane was not looked at. (`scripts/wiring-map.sh` serves `/backend-audit`, `scripts/fix-diff-check.sh` serves `/backend-fix`.)
3. **Open the list of each stack found**: [node](references/node.md), [python](references/python.md), [go](references/go.md), [jvm-dotnet](references/jvm-dotnet.md), [ruby-php](references/ruby-php.md): what each validator does with `"false"`, `""`, `null`, `3.7` and an unknown key.
4. **Take each route's body, query, params, headers and form**, then messages, webhooks and environment settings: who checks it, and what does the code receive for a wrong type, `null`, an empty string, an unknown key, one value where many are expected? For each optional field, find its column (nullable?) and the guard in the use case.

Report when the route is mounted, no later check catches the value, and you can write the payload that gets through. A known default of the declared version is evidence. One link unread: unconfirmed, with the request that settles it.

## Classes

The V-number is the proof ([`proof-oracles.md`](../../../../snippets/proof-oracles.md)).

**§1 The check never sees a class.** A body typed as an interface, alias, array of DTOs, partial, record, inline object or union with `null` passes untouched (`VB1`). Safe: `PartialType(Dto)`; a param decorator with its own schema pipe; a raw body whose parser bounds every field. V340. High on writes; medium on reads.

**§2 Nested values never checked.** Half of the pair is missing: nested validation and the child's type (`@ValidateNested` with `@Type`, `@Valid` on the element). Harmless only when the child has no rules. V340. High.

**§3 Converted before it is checked.** Implicit conversion turns `"false"` into true and `""` into 0, then validation passes; or conversion is off and the handler gets the raw string. V341. High on a filter or permission; else medium.

**§4 A silent change by the validator or a hand parse.** `Boolean("false")`, `bool(os.getenv(…))`, a fraction cut to an integer, a missing number that becomes 0, `parseInt("10ms")`, a numeric enum that accepts its key name, a required rule that refuses a valid 0 or false. V341. High on quantity, money and switches; else medium.

**§5 Optional lets `null` through.** The check skips `null` too, and the code tests only for `undefined`: a 500 at a method or NOT NULL column, or a value cleared. Also a body marked not required, and a field the author thought optional that is required. Safe: absent allowed and `null` refused; a documented clear. V342. High.

**§6 Unknown keys dropped in silence.** A misspelt optional field answers 200 with the default applied. Report when the API does not document it, or two routes differ; also where a body `id` overrides the path's, or code reads the raw input after validating. Safe: a documented tolerant reader; decoding a provider's response. V343. Medium.

**§7 One named value skips the check.** `@Body('sku') sku: string` receives an object; a repeated query key arrives as an array. A path segment is always a string. V340. Medium; high when it reaches a query (tell security).

**§8 An entry the check does not cover.** A consumer, a socket gateway, a raw adapter route, a custom decorator that returns client input, a webhook. Safe: push-only gateways; a decorator returning the signed-in user. V340 through the real transport. High.

**§9 Arrays and groups.** Element rules without "each" refuse valid input; no maximum length; one value and many arrive as different types; groups skip every rule that has no group. V344. Medium.

## Another skill's class

Operator objects, mass assignment and out-of-range business values are security's; body size is performance's; unsafe casts are code-quality's; a validation error answered 500 is `edge-error-scan`; a default applied on PATCH is `http-contract-scan` §5; 400 in one route and 422 in another is `api-consistency-audit`; a date built by conversion is `wire-format-scan` §6. One line naming the owner; pack not installed: report it here.

## Output

```
validation-boundary-scan: <framework and validator versions> · setup <file:line, options> · script | read by hand
<file:line>  <severity>  §<n>  <payload> → <what the code receives>; expected <…>. Fix: <the project's own pipe, base class or validator>. Proof: <V-number: ran | not run>
Unconfirmed: <file:line>  §<n>  <the request that settles it>
§1 checked (<params or fields asked> → <findings>) · … · §9 …     (or N/A <reason> · not run <reason> · unread <n> hits)
```

Print all nine. One wrong option is one finding with its routes counted. A test that builds its own validator proves nothing about what ships. Never hide a row instead of fixing it: a wider type, a catch around the crash, a test that sends the converted value.
