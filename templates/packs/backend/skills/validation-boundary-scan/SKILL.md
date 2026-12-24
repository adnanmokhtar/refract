---
name: validation-boundary-scan
description: "Use when asked to audit, review or check request validation, DTOs or schemas of an API or service, or when bad input was accepted, changed or answered with a 500. Finds values that reach the code unchecked or altered. Read-only."
kind: skill
pack: backend
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: validation-boundary-scan

Finds request values that reach the code unchecked, or changed before the check. A global validation step looks like a guarantee; it covers only what the framework hands it.

## Run

1. **Read the validation setup first**: where it is registered and every option (pipe, middleware, `customOptions`, serializer base, mapper bean). Most rows hang on one option.
2. With a shell: `bash <this skill's folder>/scripts/validation-boundary-scan.sh <server roots>` from the repository root. It also runs `scripts/dto-types.py`, which follows each Nest parameter type to its class. `VB0` is the setup, `VB<class>` are hits; a failed lane was not looked at. (`scripts/wiring-map.sh` serves `/backend-audit`, `scripts/fix-diff-check.sh` serves `/backend-fix`.) Without a shell, or for about 40 files or fewer: read every file whole.
3. **Open the list of each stack found**: [node](references/node.md), [python](references/python.md), [go](references/go.md), [jvm-dotnet](references/jvm-dotnet.md), [ruby-php](references/ruby-php.md). It says what each validator does with `"false"`, `""`, `null`, `3.7` and an unknown key.
4. **Take each route's body, query, params, headers and form.** Ask who checks it, and what the handler receives for a wrong type, `null`, an empty string, an unknown key, and one value where many are expected. Then ask the same of messages, webhooks and environment settings.
5. For each optional field, find its column (nullable?) and the guard in the use case.

Report when the route is mounted, no later check catches the value, and you can write the payload that gets through. A known default of the declared version is evidence. One link unread: print the row as unconfirmed with the request that settles it.

## Classes

**§1 The check never sees a class.** A body typed as an interface, an alias, an array of DTOs, a partial, a record, an inline object or a union with `null` passes untouched (`VB1`). Safe: a class; `PartialType(Dto)`; a param decorator with its own schema pipe; a deliberate raw body whose parser bounds every field. Prove (V340): a wrong type through the real app, expect 400. High on writes; medium on reads.

**§2 Nested values never checked.** The parent lacks one half of the pair: nested validation and the child's type (`@ValidateNested` with `@Type`, `@Valid` on the element). Harmless only when the child has no rules. Prove (V340): a bad child, expect 400 naming it. High.

**§3 Converted before it is checked.** Implicit conversion turns `"false"` into true and `""` into 0, then validation passes; or conversion is off and the handler gets the raw string. Safe: an explicit transform on each boolean. A date built by conversion is `wire-format-scan` §6. Prove (V341): `?active=false` reaches the code as false. High on a filter or permission; else medium.

**§4 A silent change by the validator or a hand parse.** Truthiness for booleans (`Boolean("false")`, `bool(os.getenv(…))`), a fraction cut to an integer, a missing number that becomes 0, `parseInt("10ms")`, a numeric enum that accepts its key name, a required rule that refuses a valid 0 or false. Safe: a parser that names its true and false words; a boxed or pointer field that can be missing. Prove (V341): each value is refused or becomes the documented one. High on quantity, money and switches; else medium.

**§5 Optional lets `null` through.** The field may be absent, the check also skips `null`, and the code tests only for `undefined`: `null` reaches a method or a NOT NULL column (a 500) or clears a value. Also a body marked not required, and a field the author thought optional that is required. Safe: absent allowed and `null` refused; a documented clear. Prove (V342): PATCH `{"field": null}`, expect 400. High.

**§6 Unknown keys dropped in silence.** A misspelt optional field answers 200 with the default applied. Report when the API does not document it, or two routes differ; also where a body `id` overrides the path's, or code reads the raw input after validating. Safe: a documented tolerant reader; decoding a provider's response. Prove (V343): add `typoField` at the top and nested. Medium.

**§7 One named value skips the check.** `@Body('sku') sku: string` receives an object; a repeated query key arrives as an array. Safe: a parse pipe or an assert before use; a path segment is always a string. Prove (V340). Medium; high when it reaches a query (tell security).

**§8 An entry the check does not cover.** A message consumer, a socket gateway, a raw adapter route, a custom decorator that returns client input, a webhook. Safe: push-only gateways; a decorator returning the signed-in user. Prove (V340): an invalid message through the real transport. High.

**§9 Arrays and groups.** Element rules without "each" refuse valid input; no maximum length; one value and many arrive as different types; validation groups skip rules that have no group. Prove (V344): none, one, many, too many; each group with a bad value. Medium.

## Another skill's class

Operator objects, mass assignment and out-of-range business values are security's; body size is performance's; unsafe casts are code-quality's; a validation error answered 500 is `edge-error-scan`; a default applied on PATCH is `http-contract-scan` §5; 400 in one route and 422 in another is `api-consistency-audit`. One line naming the owner; if its pack is not installed, report it here as an ordinary finding.

## Output

```
validation-boundary-scan: <framework and validator versions> · setup <file:line, options> · script | read by hand
<file:line>  <severity>  §<n>  <payload> → <what the code receives>; expected <…>. Fix: <the project's own pipe, base class or validator>. Proof: <V-number: ran | not run>
Unconfirmed: <file:line>  §<n>  <the request that settles it>
§1 checked (<params or fields asked> → <findings>) · … · §9 …     (or N/A <reason> · not run <reason> · unread <n> hits)
```

Print all nine. One wrong option is one finding with its routes counted. A test that builds its own validator proves nothing about what ships. Never hide a row instead of fixing it: a wider type, a catch around the crash, a test that sends the converted value.
