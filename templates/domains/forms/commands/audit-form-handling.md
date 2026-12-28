---
description: "Audits forms and what they submit: double orders on a second click, fields a user should not set, missing server checks, forged posts, lost input, open public forms. Read-only; ends with a verdict."
allowed-tools: [Read, Write, Grep, Glob, Bash]
---

# /audit-form-handling [form, route or path | whole repo]

What can someone send that the page would never send, and what happens to an honest user on a bad day? Reads code only; it never submits a form.

List every form beside its handler, server actions included. A page with no handler found, or a handler no page uses, stays on the list. Put `.claude/lenses/forms-review.md` to each pair, then:

- **Three lists of fields**: those the page shows, those the server takes, those that must come from the server. One in the second and third is a finding; so is a rule on the page and not on the server.
- **Five sends**: twice at once; again after a lost answer; from a page opened yesterday; with one field missing; by `curl` with one extra field and another record's id.

What refutes: a global guard or body limit, a validation pipe that drops unknown fields, a unique index, a bearer-only API. In doubt it stays, as `Unconfirmed`.

## Report

```
## /audit-form-handling: <NO-GO | GO-UNVERIFIED (<n>) | GO>   <pairs read> of <pairs found>
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <form>  <what someone can do, or what the user loses>
  Fix: <in the project's own helper>. Verify: <a request and its answer>
Unconfirmed: <path:line>  <open link> · <what settles it>
| Form | Handler | Server check | Named fields | Right to the record | Once | Forged post | Errors per field | Limits |
## What to do next
```

Rights, money and double effects first. A line per finding; one weak helper used by six forms is one line with six places. **!** in the lens is a BLOCKER, and an open one is **NO-GO**. A pair you could not read makes **GO-UNVERIFIED (n)**. Neither: **GO**.
