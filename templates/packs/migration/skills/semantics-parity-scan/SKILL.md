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

**About 60 files or fewer: read both trees whole**; put each V1 service, model, resource and job beside its V2 file and ask every class. Larger: `bash <this folder>/scripts/semantics-parity-scan.sh <v2-root> <v1-root> <migration-dir>` (no `<v1-root>`: solo mode; `LIVE=1` reads an uncommitted V1). Group **N** feeds **§N**; group 0 is engines, library versions and process zones, read first: do not report a mechanism the runtime does not have. Engine exit 1 is candidates; 2, 3 and 4 are blocked: read `ledger.txt`. `BLOCKED`, `NOT-RUN` and `N/A` mean nobody looked.

`references/look-alikes.md`: call pairs and the input that separates each. Open it once you hold a pair.

## When it is a finding

All four:
1. **Same path**: both calls compute the same field for the same route, job or report.
2. **A reachable input separates them**: a refund (negative half), a discounted line ending in half a cent, an overdue timer (negative), an Arabic name, an emoji, a tie in the sort key, an empty list, a server outside the business zone. Name it with both results.
3. **Someone sees it**: an amount stored, charged or reported, however small; a list somebody pages or takes the first of; a typed client that branches on presence. Rounding again for display only is hardening.
4. No ADR with `changes_baseline`.

A shared V2 helper that differs from V1 is one finding with N callers. One that matches V1 clears every call through it; the finding is then the call that bypasses it.

## The classes

After the first money line in a service, read on: credits, splits and reports round again further down.

1. **Rounding mode** (MG-MN-1). PHP `round` goes away from zero, `Math.round` goes up, `toFixed` rounds the binary value: −0.125 gives −0.13 and −0.12. HIGH when stored, charged or reported. Proof V363: V1 as the model, on ties, negatives and 1.005.
2. **Rounding order and allocation** (MG-MN-2). Per line, per tax group or on the total, at the same step? Do the parts of a split add up on both sides? A correct ported helper that nobody calls is the usual shape. HIGH. V363: many lines, 100.00 in three.
4. **Integer division** (MG-NUM-1). A negative dividend, or a remainder of half or more: `intdiv` truncates, `Math.floor` and Python `//` floor, `Math.round` rounds. MEDIUM; HIGH on stock, money, quota. V364.
5. **Text and look-alike calls** (MG-STR-1, PP-4). Bytes, UTF-16 units or characters; a cut inside an emoji; a split with a limit that drops the rest; index 0 read as "not found"; Turkish case. MEDIUM; HIGH when valid input is refused or stored text damaged. V365.
6. **Order** (MG-ORD-1). With no order MySQL gave primary-key order in practice, Postgres gives none. With one sort column, which row wins a tie, and are V2's ids still in time order? HIGH with paging or "first", else hardening. V366.
7. **Null, empty and missing** (MG-NULL-1). V1 sent `null` or `[]`; V2 leaves the key out or sends `{}`, perhaps behind a cast. Which typed client decodes it? MEDIUM. V367.
8. **Time zone and parsing** (MG-TZ-1). Each process's zone is the config default **and** what the deployment sets. Request dates, report days, due dates; both ends of a range parsed alike. HIGH on a report or due-date edge, else MEDIUM. V368.

**3, 9 and 10 are handed over**, their sites listed: §3 decimal precision on the wire (MG-MN-3), each V1 `decimal:N` cast → backend `wire-format-scan`; §9 plurals (MG-I18N-1) → frontend `i18n-scan` with `catalog-parity.py --v1=<V1 root>`; §10 transactions and locks (MG-TX-1), each with its V2 counterpart → database `transaction-scan`. Print `→ backend (k)`, `→ frontend (k)`, `→ database (k)`, or `N/A (owner pack <x> not installed)`.

A defect that exists whatever V1 did belongs to those packs too. A lost length rule is `surface-parity-scan` §7; how length is counted is §5 here.

## Output

One line per finding, standing alone, opening with its full path:

```
v2/src/fees/fees.service.ts:52  §1 HIGH  refund fee: V1 round() (v1/app/Services/FeeService.php:88) gives -0.13 for -0.125, V2 Math.round gives -0.12; stored on the refund. Proof V363, not run.
```

Then all ten classes: `checked (k candidates → m)`, `checked · partial`, `N/A (reason)`, `blocked (reason)`, `→ owner (k)`, `Unconfirmed-solo (k)`. Unread: `Live, unreviewed (n rows)`.

## Stops

- From reading alone a row is `[report-flagged]` with the test that would settle it; `[report-with-fix]` needs the property or replay to fail on V2 with V1 as the model.
- Refute each candidate with `../../../../snippets/refute-before-report.md` and `../../../../snippets/precedents/migration.md`; oracles in `../../../../snippets/proof-oracles.md`. A high row needs a second reader; alone, a second pass, tagged `self-verified`.
- Solo mode never says GO: every row is `Unconfirmed-solo` until a run with `--v1=<path>`. Never write into either tree.
