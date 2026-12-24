---
description: "Use when asked to audit, review or check forms and what they submit: double orders on a second click, fields a user should not set, missing server checks, forged posts, lost input, open public forms. Read-only; ends with a verdict."
allowed-tools: [Read, Write, Grep, Glob, Bash]
---

# /audit-form-handling [form, route or path | whole repo]

What can someone send that the page would never send, and what happens to an honest user on a bad day? Reads code only; it never submits a form.

## How to run

1. **Find every form with its handler**: `rg -n "<form|onSubmit|useForm|action=|useActionState|'use server'|@Post|@Put|@Patch|@Delete|\.post\(|\.patch\("`. Pair page and server. A page with no handler found, or a handler no page uses, is still on the list.
2. **Read each pair whole and freely, first**: page, schema, handler, service, and the shared guards. Note everything wrong, of any kind, with `path:line`.
3. Then put every question of `.claude/lenses/forms-review.md` to each pair in turn.
4. **Follow each field** from the page to the column. Write three lists: fields the page shows, fields the server takes, fields that must come from the server. A field in the second and third is a finding; a rule on the page and not on the server is one too.
5. **Play five sends**: twice at once; again after a lost answer; from a page opened yesterday; with one field missing; by `curl` with one extra field and another record's id.
6. **Refute**: a global guard or body limit, a validation pipe that drops unknown fields, a unique index, a bearer-only API. Drop a note only when you can quote it. In doubt it stays, as `Unconfirmed`.
7. Print everything that stands, then ask once more: what else is wrong that no question named?

## Report

```
## /audit-form-handling: <NO-GO | GO-UNVERIFIED (<n>) | GO>   <pairs read> of <pairs found>

<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <form>  <what someone can do, or what the user loses>
  Fix: <in the project's own helper>. Verify: <a request and its answer>
Unconfirmed: <path:line>  <open link> · <what settles it>

| Form | Handler | Server check | Named fields | Right to the record | Once | Forged post | Errors per field | Limits |

## What to do next
```

- Rights, money and double effects first. Every finding has its own line: one weak helper used by six forms is one line with six places.
- "It is behind sign-in" clears nothing. "The form checks it" clears nothing.
- An open BLOCKER is **NO-GO**. A pair you could not read makes **GO-UNVERIFIED (n)**.
