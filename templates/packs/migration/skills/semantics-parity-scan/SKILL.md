---
name: semantics-parity-scan
description: "Use when asked whether ported code gives the same answers as V1: rounding, integer division, text length and splitting, list order, null against missing, and time zones that differ between two languages or databases. Reads both trees, writes nothing."
kind: skill
pack: migration
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: semantics-parity-scan

"The same code in another language" is the claim, not the proof. Take one V1 calculation, find the V2 lines that compute the same field, and look for the input where they part.

## Run it

`bash <this folder>/scripts/semantics-parity-scan.sh <v2-root> <v1-root> <migration-dir>` (leave out `<v1-root>` for solo mode; `LIVE=1` reads an uncommitted V1 in place). First the paired rows for money areas, time zone, page size and length limits, then groups of `file:line`; group **N** feeds class **§N**, group 0 is engines, library versions and process zones. Engine exit 1 means candidates; 2, 3 or 4 means blocked: read `ledger.txt` in the run folder. `BLOCKED`, `NOT-RUN` and `N/A` mean nobody looked.

About 60 files or fewer: read both trees whole, and for each V1 service, model, resource and job put the V2 file beside it and ask every class. No shell: search `round`, `toFixed`, `floor`, `intdiv`, `substr`, `split`, `explode`, `indexOf`, `orderBy`, `first(`, `: undefined`, `new Date(`, `Carbon::parse`.

`references/look-alikes.md` lists the call pairs and the input that separates each. Open it once you hold a pair.

## When it is a finding

All four:
1. **Same path.** Both calls compute the same field for the same route, job or report. Two rounding calls in different features are not a pair.
2. **A reachable input separates them**: a refund (negative half), a discounted line ending in half a cent, an overdue timer (negative), an Arabic name, an emoji, a tie in the sort key, an empty list, a server not in the business zone. Name it with both results.
3. **Someone sees it**: a stored, charged or reported amount of any size; a list somebody pages or takes the first of; a typed client that branches on presence. Rounding again for display only is hardening.
4. **No ADR with `changes_baseline`** makes it intended.

A shared V2 helper that differs from V1 is one finding with N callers. A helper that matches V1 clears every call through it, and the finding is then the call that bypasses it.

## The classes

Ask each of every file. After the first money line in a service, read on: credits, splits and reports round again further down.

### 1. Rounding mode (MG-MN-1)
Same mode, on negatives and on ties? PHP `round` goes away from zero; `Math.round` goes up; `toFixed` rounds the binary value. Is the amount stored, charged or reported? HIGH. Proof V363: V1 as the model, on ties, negatives and 1.005.

```
BAD:   V1 round($fee * -1, 2)     V2 Math.round(fee * -1 * 100) / 100     (-0.125 → -0.13 and -0.12)
GOOD:  V2 one decimal helper that rounds half away from zero, as V1 does
```

### 2. Rounding order and allocation (MG-MN-2)
Does V1 round per line, per tax group or on the total, and does V2 round at the same step? When an amount is split, do the parts add up to the whole on both sides? A correct ported helper that nobody calls is the usual shape. HIGH. V363: many lines, 100.00 in three.

### 4. Integer division (MG-NUM-1)
Can the dividend be negative, or leave a remainder of half or more? `intdiv` truncates, `Math.floor` floors, `Math.round` rounds, Python `//` floors. Is the result a count someone orders or a limit someone is escalated on? MEDIUM; HIGH on stock, money, quota. V364.

### 5. Text and look-alike calls (MG-STR-1, PP-4)
Which unit does each side count: bytes, UTF-16 units, characters? Is a string cut in the middle of an emoji? Does a split with a limit keep or drop the rest? Is "found at index 0" read as "not found"? Case mapping in Turkish? MEDIUM; HIGH when valid input is refused or stored text is damaged. V365.

### 6. Order (MG-ORD-1)
A paged or first-match read with no order: MySQL gave primary-key order in practice, Postgres gives none. A sort on one column: which row wins a tie on each side, and are V2's ids still in time order? HIGH with paging or "first"; hardening when no one depends on it. V366.

### 7. Null, empty and missing (MG-NULL-1)
For each response field: V1 sent `null` or `[]`; does V2 leave the key out, or send `{}`? Does a cast hide it from the type checker? Which typed client decodes it? MEDIUM. V367.

### 8. Time zone and parsing (MG-TZ-1)
Which zone does each process run in: the config default **and** what the deployment sets? Which zone parses request dates, groups report days, computes due dates? Are both ends of a range parsed the same way? HIGH on a report or due-date edge, else MEDIUM. V368.

### 3, 9, 10. Handed over
The last group lists what the owners need. §3 decimal precision on the wire (MG-MN-3): each V1 `decimal:N` cast to backend `wire-format-scan`. §9 plurals (MG-I18N-1): frontend `i18n-scan` with `catalog-parity.py --v1=<V1 root>`. §10 transactions and locks (MG-TX-1): each V1 transaction and row lock with its V2 counterpart to database `transaction-scan`. Print `→ backend (k)`, `→ frontend (k)`, `→ database (k)`; when that pack is not installed, `N/A (owner pack <x> not installed)` and list the sites.

A defect that exists whatever V1 did (float money in a new feature) belongs to those packs. A lost length rule is `surface-parity-scan` §7; how the length is counted is §5 here.

## Output

One line per finding, standing alone, opening with its full path:

```
v2/src/fees/fees.service.ts:52  §1 HIGH  refund fee: V1 round() (v1/app/Services/FeeService.php:88) gives -0.13 for -0.125, V2 Math.round gives -0.12; stored on the refund. Proof V363, not run.
```

Then all ten classes: `checked (k candidates → m)`, `checked · partial`, `N/A (reason)`, `blocked (reason)`, `→ owner (k)`, `Unconfirmed-solo (k)`; what you did not read is `Live, unreviewed (n rows)`.

## Stops

- These classes are about behaviour. From reading alone a row is `[report-flagged]` with the test that would settle it; `[report-with-fix]` needs the property or replay to fail on V2 with V1 as the model.
- Refute every candidate with `../../../../snippets/refute-before-report.md` and `../../../../snippets/precedents/migration.md`; oracles in `../../../../snippets/proof-oracles.md`. A high row needs a second reader: alone, run a second pass and tag it `self-verified`.
- Solo mode never says GO; every row is `Unconfirmed-solo`, settled by a re-run with `--v1=<path>`.
- Do not report a mechanism the runtime does not have: read the versions first. Never write into either tree.
