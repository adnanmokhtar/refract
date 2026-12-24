---
name: surface-parity-scan
description: "Use when asked whether a port kept V1's request surface before a cutover: routes, guards, tenant scope, enum values, input rules, error codes and defaults that V1 had and V2 lost or changed. Reads both trees, writes nothing."
kind: skill
pack: migration
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: surface-parity-scan

A handler with no permission looks finished. It is a hole only because V1 had one there. So every question here is asked of a pair: what V1 did, what V2 does.

## Run it

`bash <this folder>/scripts/surface-parity-scan.sh <v2-root> <v1-root> <migration-dir>` (leave out `<v1-root>` for solo mode; `LIVE=1` reads an uncommitted V1 in place). First come the paired lanes' counts, then groups of `file:line`; group **N** feeds class **§N**. The paired rows are in `candidates.tsv` in the run folder: `lane, diff, key, attribute, V1 value, V2 value, V1 line, V2 line`. Engine exit 1 means candidates; 2, 3 or 4 means blocked: read `ledger.txt` first. A line saying `BLOCKED`, `NOT-RUN` or `N/A (V1 stack …)` means nobody looked: that class is never clean.

About 60 files or fewer: read every file of both trees instead, one V1 route file, controller, model and request class at a time, and ask each class's question of it. Take framework defaults from the version in each lockfile.

No shell: list V1's routes and middleware, then look for each one's V2 handler, guard, schema and error.

More than half the keys missing on both sides means the paths were joined wrong, not that the port is empty: add the `prefix:` row the ledger suggests (`../paired-inventory/references/record-and-pair-map.md`) before reading rows. One global middleware, guard or pipe that V2 lost is one finding with N sites.

## When it is a finding

All four:
1. **V1 does it on a live path**: some client, page, job, test or log reaches it. Dead V1 is not a loss.
2. **V2 does it nowhere that runs on that route.** Write out where you looked: global guards, pipes and filters, base classes, the ORM filter, raw SQL, the gateway or façade, the page router, `pair-map.tsv`.
3. **No record makes it intended**: an ADR with `changes_baseline`, or a pair-map row with a reason.
4. You can cite the V1 line and the V2 line (or "no counterpart").

## The classes

Ask each of every route, table, enum and request class. The second route of a controller is where the miss is.

### 1. Route or method dropped (MG-RT-1)
Which V2 handler answers this V1 method and path? A service method that was ported but has no handler is the common shape. A page now served by the web app's router is not a loss. Does the façade already send the path to V2, so it is 404 today? HIGH; MEDIUM for a form-only `_method` route. Proof V358: replay V1's route list.

### 2. Path and query shape (MG-RT-2)
Is page 1 the first page on both sides? Do clients send `a[]=x`, and does V2's query parser read it (Express 5 defaults to "simple"; Fastify uses a plain querystring)? Was a numeric route constraint lost, so text reaches the database? Trailing slash? MEDIUM; HIGH when a filter is dropped or a page cannot be reached. V358.

### 3. Permission widened (MG-AZ-1)
Where did V1 enforce it: route, group, controller constructor, policy body, request `authorize()`? What does each V2 guard do when the handler carries no metadata: does it return true? A route moved out of an admin group into its own controller loses the group's role: compare roles, not only abilities. Compare policies after reading both bodies, never by name. BLOCKER on data or money, else HIGH. V359.

```
BAD:   V1 Route::post('/{id}/void')->middleware('can:payments.void')     V2 @Post(':id/void')  (guard passes a handler with no metadata)
GOOD:  V2 @Post(':id/void') @Permissions('payments:void')
```

### 4. Permission narrowed (MG-AZ-2)
Which roles held the V1 ability in the seed, and which hold the V2 one? A role that worked and now gets 403 with no ADR is MEDIUM. V359.

### 5. Tenant or owner scope lost (MG-AZ-3)
For each V1 table with a global scope or an owner check in a policy: does every V2 read and write carry it? An ORM filter never touches raw SQL. Is the filter on by default, and on for this request? Exports and reports may bypass on purpose: did V1 too? BLOCKER. V359, the cross-tenant cell.

### 6. Enum and vocabulary drift (MG-VO-1)
Compare each value set letter by letter, on the wire and in the stored column: a respelled value, a missing one, a numeric enum that starts at 0 where V1 starts at 1. Do copied rows keep the old spelling? Label-only is LOW, else HIGH. V360.

### 7. Validation drift (MG-VA-1)
Field by field: required, null, type, max, min, pattern, allowed values. Is V1's global trim and empty-to-null **registered** on V2, or only defined, or only on one controller? Does a longer accepted value still fit the column? V2 accepts more: HIGH; less: MEDIUM. V361, compare the stored value too.

### 8. Error status, code and envelope (MG-ER-1)
For each V1 exception: the same status, the same machine code, the same field list (all errors, not only the first)? Message text may differ. HIGH when a client branches on it, else MEDIUM. V362.

### 9. Silent defaults (MG-SD-1)
For every field a client may leave out (page size, sort, currency, model defaults): what does V2 store or return? MEDIUM; HIGH on money or a stored value. V358 with optional fields left out.

One step higher when the façade already sends the route to V2; one lower behind a flag nothing can turn on.

## Owners

§3 and §5 are graded by security's `@api-security-reviewer` and `@tenant-isolation-reviewer` when that pack is installed: hand over the row and print `→ security (k)`. Without it report them here, tagged `security-class (owner pack security not installed)`. Mail, audit rows and jobs behind a route: `side-effect-parity-scan`. Rounding, text, order, time: `semantics-parity-scan`. Soft-deleted rows in reads: `data-cutover-orchestrate` §7. A defect V1 never had an opinion on belongs to the backend detectors.

## Output

One line per finding, standing alone, opening with its full path:

```
v2/src/payments/payments.controller.ts:31  §3 BLOCKER  POST /payments/{}/void: V1 can:payments.void (v1/routes/api.php:40); V2 has no permission and the guard passes it. Proof V359: clerk 403 → 201. Fix: @Permissions('payments:void').
```

Then every class by number: `checked (k candidates → m)`, `N/A (reason)`, `blocked (reason)`, `→ security (k)`, `Unconfirmed-solo (k)`; a lane the engine calls partial is `checked · partial`. What you did not read is `Live, unreviewed (n rows)`.

## Stops

- A lane row or a hit is a candidate. Refute it with `../../../../snippets/refute-before-report.md` and `../../../../snippets/precedents/migration.md` before you report it; the oracles are in `../../../../snippets/proof-oracles.md`. High and blocker rows need a second reader: alone, run a second pass and tag them `self-verified`.
- Solo mode never says GO. §3, §5 and the global rows of §7 may be findings from a fresh record; every other class is `Unconfirmed-solo`, settled by a re-run with `--v1=<path>`. A stale record gives unconfirmed rows only.
- Never add a pair-map row, a role or `@Public()` to quiet a row. Never write into either tree.
