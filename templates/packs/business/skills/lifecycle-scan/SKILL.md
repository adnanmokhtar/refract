---
name: lifecycle-scan
description: "Draws the status graph from the code and finds states nothing reaches or leaves, moves the declared flow forbids, linked records that contradict, provider events nobody handles, and changes with no history. For any record with a status (payment, booking, subscription) and for webhooks."
kind: skill
pack: business
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: lifecycle-scan

A status graph lives in three places: the list of states, the allowed moves, and the writes. Reading one hides the fault; this puts them side by side.

**Run** from the repo root: `OUT=<folder outside the repo> bash <this skill's folder>/scripts/lifecycle-scan.sh <server root>...`. Group N feeds §N; a hit is a candidate. Exit 3 and `BLOCKED` mean not searched, never "none found". It also runs `scripts/status-graph.py`, which writes `$OUT/graph/` (`states.tsv`, `edges.tsv`, `writes.tsv`, `report.txt`); if that did not build, §1 to §3 are `blocked`. Its `ambiguous` and `implied` writes and `undetermined` traps are to be read, never counted. What it reads in each language: `references/typescript.md`, `references/python.md`, `references/ruby.md`, `references/php.md`, `references/jvm.md`, `references/go.md`, `references/sql.md`; a shape not listed there is read by hand.

Up to about 60 files, or no Bash: read them whole and make the table yourself, per machine: state · who writes it · guard on the write · moves out · final or not.

Ask each at every place it applies, in every service:

| § | Class | Question |
|---|---|---|
| 1 | LC-1 medium | Is there a state no write, table row, library event, default, import or provider sync reaches, while a filter or report still waits for it? Do the database and the code list different states? |
| 2 | LC-2 high | Is there a non-final state with no way out (job, provider event, admin repair), or no final state? What does the setter do with a state missing from its table: lock, free or crash? |
| 3 | LC-3 medium | Do the written lifecycle and the allowed moves differ, either way? Nothing written: `N/A (no declared lifecycle)`, and name the gap. |
| 4 | LC-4 high | Can a crash, retry or second handler leave two linked statuses that contradict, with no job that finds such pairs? |
| 5 | LC-5 high | Is a subscribed event (code, infrastructure files, dashboard export) neither handled nor on an ignore list? Can a late or repeated one push a settled record back? |
| 6 | LC-6 medium | Does a record of money, access or consent change status with no who, from, to and when, in the same transaction? |

## Prove, report

- **Refute** every row by [`refute-before-report.md`](../../../../snippets/refute-before-report.md) (§ 8: who does it) and the settled cases in [`precedents/business.md`](../../../../snippets/precedents/business.md). Its proof is the heading that names its § in [`proof-oracles/`](../../../../snippets/proof-oracles.md) (grep `lifecycle-scan`).
- **Per finding:** the machine and its source · `file:line` · §, `BIZ-` id, severity (lower for a low-stakes switch) · the state or move, and the write that makes it so or "none after searching …" · the fix in the project's own table, library config or setter. End with the counts and **every** § as `checked (hits → findings)`, `N/A (why)`, `blocked (group)`, `→ owner (n)` or `Live, unreviewed (n)`.
- **Routed, not graded:** a library that swallows an illegal move, or a write outside it (backend `state-transition-scan`, which reads this graph); a lost concurrent write (database `transaction-scan`); steps a client can skip or statuses it can set (security `logic-race-scan`, `@api-security-reviewer`); repeated delivery (distributed-systems `messaging-scan`). In this pack: money on a reversal `ledger-scan` §7, refund share `pricing-rule-scan` §9, a missing undo `check-business-coverage`.
- **Never propose** widening the table to hide a trap, a catch-all that marks unknown events handled, or deleting a state something still reads. Whether a final state may reopen, which events matter and what needs history are the owner's decisions: name them and stop.
