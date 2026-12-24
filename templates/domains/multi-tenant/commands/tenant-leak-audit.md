---
description: "Use when asked to audit, review or check whether one customer can see or change another's data in a shared app, before release or after adding a table, cache, job, export or socket. Finds queries, keys, files, jobs and joins with no tenant, and a tenant taken from the request. Read-only."
allowed-tools: [Read, Grep, Glob, Bash]
---

# /tenant-leak-audit [<module or path>]

Finds every way tenant A can reach tenant B. Changes no code.

`/security-audit` asks this among many classes; this command asks only this, in every store.

## How to run

1. **Know the design first.** What is the tenant column? What adds the filter, and which ORM calls does it miss at this version? Where is the tenant decided? Which tables are global on purpose, and where is that written? List the tables with **no** tenant column before reading queries.
2. **Scope.** All data access, migrations, cache, search, storage, queue, schedule, socket, webhook, export and admin code. Count the files.
3. **Read every file whole, freely, first.** Note everything wrong with `path:line`. Then act as A with one of B's ids on every route: read, change, delete.
4. **Search for what reading missed**: raw SQL and builder calls, `upsert`, bulk calls, scope switches (`unscoped`, `withoutGlobalScope`, `filters: false`, `skipTenantPrefix`), `tenantId` in bodies, queries, params and headers, key strings built by hand, module-level maps.
5. **Then put each question below to every place it applies.** One safe repository clears no other.
6. **Refute.** Drop a note only when you can quote the filter, key helper, policy or written list that covers *this* call. "No caller does that today" clears nothing. In doubt it stays, as `Unconfirmed`.
7. **Print everything that stands**, then ask: which store have I not looked at?

## The questions

**!** blocker. *Safe* is what clears it.

**Who decides**
- W1 ! Is the tenant read from body, query, path or header and used without a membership check?
- W2 ! With no tenant in the context, does code return everything, use a default, or stop? *Safe:* stops.
- W3 Is membership checked again after a user is removed, or does an old token still work?
- W4 Is a webhook's tenant looked up before its signature is verified, or believed from the body?

**Database**
- D1 ! Which read has no tenant: raw SQL, joins, subqueries, counts, sums, reports, "find by id"?
- D2 ! Which write has none: update, delete, upsert, bulk, soft delete and restore?
- D3 ! Does an insert or update accept `tenant_id`, or a parent id nobody checked? *Safe:* a foreign key with the tenant in it.
- D4 Does a new table lack `tenant_id NOT NULL`, its key and index? Is a unique key global?
- D5 Do deletions cascade across tenants, or erase a ledger or audit table?
- D6 Row policies present: does the app connect as a role they do not bind? Is the setting reset on pooled connections?

**Beside the database**
- B1 ! Cache, in-process map, memo, HTTP or page cache: is the tenant in the key, and in the call that clears it?
- B2 ! Files: is the tenant in the path, and ownership checked before a link is signed?
- B3 ! Search, vector store, analytics, exports: is the same filter on this second path, and set by the server?
- B4 ! Job, event, schedule, dead-letter replay: does it run in the right tenant?
- B5 ! Socket rooms: is the right to join checked for each room?
- B6 Do locks, rate limits, sequences or idempotency keys collide between tenants?
- B7 Do logs, error text, autocomplete, "already taken" messages or number gaps tell A about B?

**On purpose**
- P1 Is each cross-tenant path separately named, behind a platform role, and logged?
- P2 Does acting on behalf of a tenant end, and say who really acted?
- P3 Does every tenant repository have a two-tenant test for reads **and** writes?

## Exemptions

`tenant-leak:ignore` on the line, with the reason and a decision record. Print them all; one with no reason is a finding.

## Report

```
## /tenant-leak-audit: <NO-GO | GO-UNVERIFIED (n) | GO>   scope=<…>   <n> files read
Design: tenant column <…> · filter added by <path:line>, does not reach <calls> · tables without a tenant <list>
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <W1 … P3 | other>  <what A sends and what of B is read or changed>. Fix: <in the project's own base or helper>. Verify: <two-tenant test>
Unconfirmed: <path:line>  <class>  <what is open> · <request or test that settles it>
Classes: W1 <found n | looked, none | N/A why> … P3 · other <n>
## What to do next
```

Every confirmed finding has its own line, low ones too, worst first, each complete by itself. NO-GO: a BLOCKER or HIGH. GO-UNVERIFIED: a high item open, or a file or store not read.
