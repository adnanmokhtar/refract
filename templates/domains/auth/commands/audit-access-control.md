---
description: "Use when asked to audit, review or check access control, permissions, roles, IDOR, or who can open which endpoint: lists every route with its guard and its owner check. Read-only; ends with a verdict."
allowed-tools: [Read, Write, Grep, Glob, Bash]
---

# /audit-access-control [path]

Every door, who may open it, and whose data is behind it. Read-only; send no request except to a local server you were told to use, with test users.

## How to run

1. **List every door.** Let the framework print its routes if it can; else find decorators, router files, file-based routes, server actions, GraphQL resolvers, socket events, public file paths, functions. Compare with the API spec. A door left out is the commonest miss: write the count and how you got it.
2. **Read the guard, the policy, the sign-in code, then each handler with its query, whole, freely, first.** Note everything wrong, of any kind, with `path:line`.
3. **For each door, one by one:**
   - Which line refuses a stranger? Which line refuses a signed-in user without the right?
   - Which ids does the caller choose (path, body, query, nested, in a list)? For each, which line ties it to the caller's tenant or ownership? A parent checked and its child not is a hole.
   - Do list, search, count, export and file links hold the same filter as the detail?
   - Writes: can the body set role, tenant, owner, price or status? Is the new parent of a moved row checked too?
   - Two doors to one thing: is the weaker one as strict?
4. **Then put every question of `.claude/lenses/auth-review.md` to the sign-in, session, token and account code.**
5. **Refute.** Drop a note only when you can quote what makes it right: a global guard, a base repository's filter, row-level security that is on for this role, a public marker with a reason. Then ask what steps around that: raw SQL, an admin client, a job. In doubt it stays, as `Unconfirmed`.
6. **Print everything that stands**, then ask once more: what else is wrong that no question named?

## Report

```
## /audit-access-control: <NO-GO | GO-UNVERIFIED (<n>) | GO>   <n> doors (<how counted>) · <n> files read
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <METHOD path>  <who does what, and what they get>. Fix: <in the project's own guard or repository>. Verify: <request with the second user, and its answer>
Unconfirmed: <path:line>  <open link> · <request that settles it>

| Door | Meant for | Guard | Caller's ids | Owner or tenant check |
| <METHOD path> | public / signed in / <right> | <path:line or NONE> | <names or none> | <path:line, NONE or n/a> |
## What to do next
```

- Every door has a row. Every hole has its own line, worst first, even when one fix closes ten.
- A name proves nothing: `/admin/*` may be open, `/public/*` may hand out tenant data.
- Severity as in the lens. **NO-GO**: a BLOCKER or HIGH. **GO-UNVERIFIED (n)**: none, but n open items or doors not read. **GO**: neither.
- For injection, uploads, secrets and the rest: `/security-audit`, when the security pack is installed.
