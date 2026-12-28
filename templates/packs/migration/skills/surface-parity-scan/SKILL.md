---
name: surface-parity-scan
description: "Use when asked whether a port kept V1's request surface before a cutover: routes, guards, tenant scope, enum values, input rules, error codes and defaults that V1 had and V2 lost or changed. Reads both trees, writes nothing."
kind: skill
pack: migration
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: surface-parity-scan

A handler with no permission looks finished. It is a hole only because V1 had one there: every question is asked of a pair.

## Run it

**About 60 files or fewer: read every file of both trees whole**, one V1 route file, controller, model and request class at a time, and put each class to it. Framework defaults come from the version in each lockfile.
Larger: `bash <this folder>/scripts/surface-parity-scan.sh <v2-root> <v1-root> <migration-dir>` (no `<v1-root>`: solo mode; `LIVE=1` reads an uncommitted V1). Group **N** feeds **§N**; the paired rows are in `candidates.tsv` in the run folder. Engine exit 1 is candidates; 2, 3 and 4 are blocked: read `ledger.txt` first. `BLOCKED`, `NOT-RUN` and `N/A (V1 stack …)` mean nobody looked: never a clean class.

More than half the keys missing on both sides means the paths were joined wrong, not that the port is empty: add the `prefix:` row the ledger suggests (`../paired-inventory/references/record-and-pair-map.md`) first. One global middleware, guard or pipe lost is one finding with N sites.

## When it is a finding

All four, with the V1 line and the V2 line (or "no counterpart"):
1. V1 does it on a path something live reaches.
2. V2 does it nowhere on that route. Write where you looked: global guards, pipes and filters, base classes, the ORM filter, raw SQL, the gateway or façade, the page router, `pair-map.tsv`.
3. No ADR with `changes_baseline` and no pair-map reason makes it intended.
4. A client, a stored value or a caller's rights change.

## The classes

Ask each of every route, table, enum and request class; the second route of a controller is where the miss is.

1. **Route or method dropped** (MG-RT-1). The common shape: the service method was ported and has no handler. A page the web app's router now serves is not a loss. HIGH; MEDIUM for a form-only `_method` route. Proof V358: replay V1's route list.
2. **Path and query shape** (MG-RT-2). First page 0 or 1; `a[]=x` under V2's query parser (Express 5 defaults to "simple", Fastify to a plain querystring); a numeric route constraint lost, so text reaches the database; the trailing slash. MEDIUM; HIGH when a filter drops or a page cannot be reached. V358.
3. **Permission widened** (MG-AZ-1). V1 may enforce it on the route, group, controller constructor, policy body or request `authorize()`. Does a V2 guard return true when the handler carries no metadata? A route moved out of an admin group loses the group's **role**: compare roles, not only abilities, and policies by body, never by name. BLOCKER on data or money, else HIGH. V359.
4. **Permission narrowed** (MG-AZ-2). Compare the roles each seed grants. A role that worked and gets 403 with no ADR: MEDIUM. V359.
5. **Tenant or owner scope lost** (MG-AZ-3). Each V1 global scope and each owner check inside a policy, on every V2 read and write. An ORM filter never touches raw SQL; is it on by default, and on this request? Exports may bypass on purpose: did V1's? BLOCKER. V359, the cross-tenant cell.
6. **Enum and vocabulary drift** (MG-VO-1). Letter by letter, on the wire and in the column; a numeric enum that starts at 0 where V1 starts at 1; copied rows that keep the old spelling. Label-only LOW, else HIGH. V360.
7. **Validation drift** (MG-VA-1). Field by field: presence, null, type, limits, pattern, values. Is V1's global trim and empty-to-null **registered** on V2, or only defined, or only on one controller? Does a longer accepted value fit the column? V2 accepts more: HIGH; less: MEDIUM. V361, comparing the stored value too.
8. **Error status, code and envelope** (MG-ER-1). Per V1 exception: status, machine code, field list (all errors, not only the first). Message text may differ. HIGH when a client branches on it, else MEDIUM. V362.
9. **Silent defaults** (MG-SD-1). Each field a client may leave out: page size, sort, currency, model defaults. MEDIUM; HIGH on money or a stored value. V358 with optional fields left out.

One step higher when the façade already sends the route to V2; one lower behind a flag nothing can turn on.

## Owners

§3 and §5 go to security's `@api-security-reviewer` and `@tenant-isolation-reviewer` when that pack is installed: `→ security (k)`; else report them here, tagged `security-class (owner pack security not installed)`. Mail, audit rows and jobs behind a route: `side-effect-parity-scan`. Rounding, text, order, time: `semantics-parity-scan`. Soft-deleted rows in reads: `data-cutover-orchestrate` §7. A defect V1 had no opinion on: the backend detectors.

## Output

One line per finding, standing alone, opening with its full path:

```
v2/src/payments/payments.controller.ts:31  §3 BLOCKER  POST /payments/{}/void: V1 can:payments.void (v1/routes/api.php:40); V2 has no permission and the guard passes it. Proof V359: clerk 403 → 201. Fix: @Permissions('payments:void').
```

Then every class by number: `checked (k candidates → m)`, `checked · partial`, `N/A (reason)`, `blocked (reason)`, `→ security (k)`, `Unconfirmed-solo (k)`. Unread: `Live, unreviewed (n rows)`.

## Stops

- Refute each candidate with `../../../../snippets/refute-before-report.md` and `../../../../snippets/precedents/migration.md`; oracles in `../../../../snippets/proof-oracles.md`. High and blocker rows need a second reader; alone, a second pass, tagged `self-verified`.
- Solo mode never says GO. From a fresh record §3, §5 and the global rows of §7 may be findings; the rest is `Unconfirmed-solo` until a run with `--v1=<path>`, and so is everything from a stale record.
- Never add a pair-map row, a role or `@Public()` to quiet a row. Never write into either tree.
