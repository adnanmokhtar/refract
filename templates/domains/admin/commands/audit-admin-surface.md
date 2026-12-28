---
description: "Audits the admin panel, back office, support console or act-as-user feature: who can do what, is every action recorded, what can one click destroy. Read-only; ends with a verdict. Not for customer routes (/audit-access-control)."
allowed-tools: [Read, Write, Grep, Glob, Bash]
---

# /audit-admin-surface [path]

Every staff action, one by one. Read-only: never call an admin route, never start an act-as session.

List every action: routes, pages, server actions, GraphQL fields, scripts, generated panels, and customer-side routes that staff power opens; let the router print its own list if it can. Nothing found: ask where staff work, never write "no admin surface, safe".

Put every question of `.claude/lenses/admin-review.md` to each action, reads as well as writes. A shared wrapper clears only the handlers that call it. For each action follow: the check, to the line that refuses (in the menu only is no check); the audit write, inside the transaction, after it, not awaited or absent; the tenant, from the staff member, the target row or the request; for bulk, the line that counts.

What refutes: a guard on the router or base class, a database trigger that writes the row, network rules in the deploy files, a masked view. In doubt it stays, as `Unconfirmed`.

## Report

```
## /audit-admin-surface: <NO-GO | GO-UNVERIFIED (<n>) | GO>   <n> actions · <n> files read
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <action>  <who can do what to whom, and what no record shows>. Fix: <in the project's own helper>. Verify: <request or test>
Unconfirmed: <path:line>  <action>  <open link> · <what settles it>
| Action | Handler | Check | Audit | Tenant | Fresh sign-in | Bulk | Personal data |
| <name> | <path:line> | capability / flag / none | with / after / not awaited / none | scoped / capability / open | yes / no / n/a | cap, second person / none / n/a | masked / open / n/a |
## What to do next
```

Every action has a row, clean ones too; every finding a line, worst first; **!** in the lens is a BLOCKER. **NO-GO**: a BLOCKER or HIGH. **GO-UNVERIFIED (n)**: only open items. **GO**: neither. Name what you did not read, and any surface outside this repository (a hosted panel, a database console).
