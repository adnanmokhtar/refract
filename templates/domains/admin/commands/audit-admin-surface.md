---
description: "Use when asked to audit, review or check the admin panel, back office, support console or act-as-user feature: who can do what, is every action recorded, what can one click destroy. Read-only; ends with a verdict."
allowed-tools: [Read, Write, Grep, Glob, Bash]
---

# /audit-admin-surface [path]

Every staff action, one by one. Read-only: never call an admin route, never start an act-as session.

## How to run

1. **List every action.** Routes, pages, server actions, GraphQL fields, scripts and generated panels: `rg -in 'admin|back-?office|staff|superuser|is_staff|impersonat|act.?as|support'`, plus the router's own list if it can print one. A customer-side route that staff power opens counts. Nothing found: ask where staff work, and never write "no admin surface, safe".
2. **Read each handler, its guard, the wrapper and the audit writer whole, freely, first.** Note everything wrong, of any kind, with `path:line`.
3. **Then put every question of `.claude/lenses/admin-review.md` to each action in turn**, reads as well as writes. A shared wrapper clears only the handlers that call it.
4. **Trace, per action:**
   - The check, from the route to the line that refuses. Found only in the menu or page: not a check.
   - The audit write: inside the transaction of the change, after it, not awaited, or absent.
   - The tenant: from the staff member's context, from the target row, or from the request.
   - Bulk: the line where the targets are counted, and whether approval runs on the same ids.
   - Act-as: which session is created, what ends it, and which id later rows carry.
5. **Refute.** Drop a note only when you can quote what makes it right: a guard on the router or base class, a database trigger that writes the audit row, network rules in the deploy files, a masked view. In doubt it stays, as `Unconfirmed`.
6. **Print everything that stands**, then ask once more: what else is wrong that no question named?

## Report

```
## /audit-admin-surface: <NO-GO | GO-UNVERIFIED (<n>) | GO>   <n> actions · <n> files read
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <action>  <who can do what to whom, and what no record shows>. Fix: <in the project's own helper>. Verify: <request or test>
Unconfirmed: <path:line>  <action>  <open link> · <what settles it>

| Action | Handler | Check | Audit | Tenant | Fresh sign-in | Bulk | Personal data |
| <name> | <path:line> | capability / flag / none | with / after / not awaited / none | scoped / capability / open | yes / no / n/a | cap, second person / none / n/a | masked / open / n/a |
## What to do next
```

- Every action has a row, clean ones too. Every confirmed finding has its own line, worst first; one handler can hold three.
- Severity as in the lens. **NO-GO**: a BLOCKER or HIGH. **GO-UNVERIFIED (n)**: none, but n open items. **GO**: neither.
- Name what you did not read, and any surface that lives outside this repository (a hosted panel, a database console).
