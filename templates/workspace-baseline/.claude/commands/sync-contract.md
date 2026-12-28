---
description: After an API contract change, derive the diff from the producer, find every consumer in the workspace and propose the edits. Reports, never applies.
kind: command
pack: workspace-baseline
allowed-tools: [Read, Grep, Glob, Bash, Task]
---

# /sync-contract [<producer-repo> or <endpoint>]

The producer's code is the truth; consumers align to it. Applying the edits is `/cross-repo-task`.

## 1. What changed

**Derive it; do not ask the user.** The field a person forgets to mention is the one that breaks. Read the producer's `CLAUDE.md` for where the contract lives,
then stop at the first source that gives old and new shapes, and record which:

1. The committed spec: `git -C <producer> diff <base>..HEAD -- '*openapi*' '*swagger*' '*.proto' '*.graphql'`.
2. The DTOs or serializers, same diff.
3. The same two without `<base>..HEAD`: work in progress.
4. The spec against the last published one, when history is squashed.
5. The user, last. The report then says that the change set is theirs and may be incomplete.

`<base>` is the last deploy tag, else `origin/HEAD`. One row per field, before opening any consumer:

| Endpoint / type | Field | Was | Now | Class |
|---|---|---|---|---|

Class it by `api-contract.md` § Evolution rules (backend pack). Without that pack, say so and use: a new endpoint, a new optional field = additive; removed, renamed or
retyped, a new required input, tighter validation, a changed error code = breaking.

Watch the ones that break **silently**: optional becomes required, non-null becomes nullable, an enum or union gains a member, an error code a client keys on.

## 2. Who consumes it

Every repo of `PROJECTS.md` whose role is a consumer; the forgotten admin panel is the outage. Four searches, because each misses what another finds:

```bash
rg -n --hidden -g '!node_modules' -g '!dist' -g '!*.lock' \
   -e '<endpoint-path>' -e '<TypeName>' -e '<field-name>' <consumer-repo>/
```

- The path, also without its prefix: URLs are built from pieces.
- The type name.
- The field name: destructuring, templates, fixtures.
- A checked-in generated client: when it is stale no field search hits it. The fix is its generate command, never a hand edit.

List every hit, and every empty repo as empty.

## 3. How each one can be verified

| Consumer's types | Check | Label |
|---|---|---|
| Generated from the spec | regenerate, typecheck: that diff is the impact list | `verified: regenerated` |
| Shared package | bump, typecheck both sides | `verified: shared-types` |
| Contract test | run it on the new shape | `verified: contract-test` |
| Hand-written | typecheck finds a rename, never a removed field still declared | `unverified: hand-written` |
| Nothing | — | `unverified: none` |

## 4. Report

```
CONTRACT SYNC — <producer-repo> → <N> consumer(s)
Change set derived from: <source>              Base: <ref>

CHANGES
  <endpoint/type>.<field>: <was> → <now>     [breaking]

PER-REPO IMPACT
  <consumer-repo>   [<label>]
    <file:line>  <excerpt>          → <exact edit>
    i18n keys to add: <key> (<every locale it ships>)
  <consumer-repo>   searched, 0 hits (4/4 searches empty)

BLOCKED
  <repo> — consumes <field>, out of scope this run: version or widen scope

NEXT: /cross-repo-task to execute — producer ships first, backward-compatible.
```

**Refuse to write**: an edit without the consumer's `file:line`; a change without the old and new names and types; "looks fine" or "no consumers" without the line or
the empty searches; "etc." in a list; a consumer patched around a producer change nobody shipped (halt).

One consumer that needs a deep walk: `@api-contract-sentry` in that repo (frontend pack).
