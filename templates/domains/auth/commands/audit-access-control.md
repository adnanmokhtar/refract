---
description: "Audits access control, permissions, roles and IDOR: lists every route with its guard and its owner check, and says who can open what. Read-only; ends with a verdict. Injection, uploads, secrets: /security-audit."
allowed-tools: [Read, Write, Grep, Glob, Bash]
---

# /audit-access-control [path]

Every door, who may open it, and whose data is behind it. Read-only; send no request except to a local server you were told to use, with test users.

**List every door**, and write the count and how you got it: a door left out is the commonest miss. Let the framework print its routes; else decorators, router files, file-based routes, server actions, GraphQL resolvers, socket events, public file paths, functions. Compare with the API spec.

For each, with the guard, the policy and the handler's query open:

- Which line refuses a stranger? Which one a signed-in user without the right?
- Which ids does the caller choose (path, body, query, nested, in a list), and which line ties each to their tenant or ownership? A parent checked and its child not is a hole.
- Do list, search, count, export and file links hold the same filter as the detail?
- Can the body set role, tenant, owner, price or status? Is the new parent of a moved row checked?
- Two doors to one thing: is the weaker as strict?

Then `.claude/lenses/auth-review.md` on the sign-in, session, token and account code. What refutes: a global guard, a base repository's filter, row-level security that is on for this role, a public marker with a reason. Then ask what steps around that: raw SQL, an admin client, a job. In doubt it stays, as `Unconfirmed`.

## Report

```
## /audit-access-control: <NO-GO | GO-UNVERIFIED (<n>) | GO>   <n> doors (<how counted>) · <n> files read
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <METHOD path>  <who does what, and what they get>. Fix: <in the project's own guard or repository>. Verify: <request with the second user, and its answer>
Unconfirmed: <path:line>  <open link> · <request that settles it>
| Door | Meant for | Guard | Caller's ids | Owner or tenant check |
| <METHOD path> | public / signed in / <right> | <path:line or NONE> | <names or none> | <path:line, NONE or n/a> |
## What to do next
```

Every door has a row; every hole a line, worst first, even when one fix closes ten. A name proves nothing: `/admin/*` may be open. An open door, an object with no owner check, or **!** in the lens is a BLOCKER. **NO-GO**: a BLOCKER or HIGH. **GO-UNVERIFIED (n)**: only open items or doors not read. **GO**: neither.
