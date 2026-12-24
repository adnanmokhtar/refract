---
name: lifecycle-scan
description: "Use when asked to check order, payment or subscription statuses, a workflow, state transitions or webhook handling. Finds states nothing reaches or leaves, steps the declared flow and the code disagree on, records whose statuses contradict, provider events nobody handles and status changes with no history."
kind: skill
pack: business
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: lifecycle-scan

Every record with a status has a graph, drawn or not. It is spread over three places: the list of states (enum, union, database check), the allowed moves (a transition table or a state library) and the writes that set the status. Reading one of the three hides the fault, so put them side by side.

## Run it

- **About 60 files or fewer, or no Bash:** read them whole, note everything wrong, then put each question to them. "Words" are search terms.
- **Larger:** from the repo root, `OUT=<folder outside the repo> bash <this skill's folder>/scripts/lifecycle-scan.sh <server root>...`. Group N feeds §N. Exit 3 (nothing searched) and `BLOCKED` (that group not searched) are never "none found".
- Open one stack page, for the stack you found: `references/typescript.md`, `references/python.md`, `references/ruby.md`, `references/php.md`, `references/jvm.md`, `references/go.md`, `references/sql.md`.
- The script also runs `scripts/status-graph.py`, which writes `$OUT/graph/` (`states.tsv`, `edges.tsv`, `writes.tsv`, `report.txt`): states, moves, unreachable and trap states, and each write with its guard. If it did not build, §1 to §3 are `blocked`. `ambiguous` and `implied` rows are to be read, never counted. `undetermined` traps: read the writers.
- **By hand:** per machine, a table of state · who writes it · guard on the write · moves out · final or not. Money, order and subscription machines first.

## Classes

Answer each at every place it applies, in every service: one hit does not finish a class. **Safe** clears a place. **Proof** names a row of [`proof-oracles.md`](../../../../snippets/proof-oracles.md): grep the number in the `proof-oracles/` folder beside it, never open a whole file.

**§1 LC-1, medium: is there a state nothing reaches?** For each declared state look for a write, a table row that leads to it, a library event, the default, an import or a provider sync. Does a filter, tab or report still wait for it? Do the database and the code list different states? Words: the state's name; `status:`, `.status =`, `set status`. **Safe:** old states, documented and locked. **Proof V474:** declared minus reached is empty or the documented list.

**§2 LC-2, high: is there a state nobody can leave?** For each state not meant to be final, find the move out: a table row, a job, a provider event, an admin repair. Read the setter: does a state missing from the table mean locked, free, or a crash? Is there any final state? Words: `TRANSITIONS`, `canTransition`, `final`. **Safe:** a declared reversal table. **Proof V474:** from the first state, every state reaches a final one.

**§3 LC-3, medium: do the declared flow and the code agree?** Compare the written lifecycle (`ai/business-flows.md`, `ai/business-rules.md`, a diagram, a decision record) with the moves the code allows, both ways: a needed step missing, or a forbidden step allowed. It may exist under another name. Nothing declared: `N/A (no declared lifecycle)`, and name the gap. Words: `-->`, `stateDiagram`, `lifecycle`. **Safe:** an audited admin repair. **Proof V474**, against the declared moves.

**§4 LC-4, high: can two linked records contradict each other?** Find code that writes two statuses (order and payment, shipment and order). Can a crash, retry or second handler leave one written and not the other? Does a job find such pairs? Words: `paid`, `captured`, `failed`, `transaction`. **Safe:** one transaction; an event the second record consumes once; a written policy that allows the pair. **Proof V475:** random steps over the real handlers, checking the pair after each.

**§5 LC-5, high: is every provider event covered, in any order?** List the event types subscribed to (code, infrastructure files, dashboard export) and those the handler names. Is each one handled or on an ignore list? Before a mapped status is written, is the move checked, or can a late or repeated event push a settled record back? Words: `event.type`, `webhook`, `enabled_events`, `mapStatus`. **Safe:** an explicit ignore list; fetching the provider's object first. **Proof V476:** replay real events doubled and shuffled; same final state.

**§6 LC-6, medium: is each change recorded?** For orders, payments, subscriptions, invoices, roles and consent, does every write leave who, from, to and when, in the same transaction, directly or through a subscriber or interceptor? Words: `history`, `audit`, `status_log`. **Safe:** a low-stakes switch. **Proof V482:** one history row per move; none after a rollback.

## Keep or drop

A hit is a finding only when production reaches the line (not a test, seed or finished migration); the library's version and its protection setting came from the lockfile and config; no other layer stops it; and the proof fired, or you can cite both the rule and the line that breaks it. Else it is **Unconfirmed**, with the check that settles it. Refute each with [`refute-before-report.md`](../../../../snippets/refute-before-report.md) and the cleared cases in [`precedents/business.md`](../../../../snippets/precedents/business.md).

Not graded here (one line each, tagged with the owner, or `owner pack not installed`): a library that swallows an illegal move, or a write outside it (backend `state-transition-scan`, which reads this graph); a status write that loses a concurrent one (database `transaction-scan`); steps a client can skip (security `logic-race-scan`) or statuses it can set (`@api-security-reviewer`); repeated or reordered delivery (distributed-systems `messaging-scan`). In this pack: money on a reversal `ledger-scan` §7, refund share `pricing-rule-scan` §9, whether the person has an undo at all `check-business-coverage`.

## Report

Per finding: the machine and its source · `file:line` · §, `BIZ-` id, severity (lower for a low-stakes switch) · the state or move, and the write that makes it so or "none after searching …" · the fix in the project's own table, library config or setter.

End with the counts (candidates, findings, unconfirmed, refuted) and **every** §, §1 to §6: `checked (hits → findings)`, `N/A (why)`, `blocked (group)`, `→ owner (n)` or `Live, unreviewed (n)`.

## Stop

- A high or critical row is not confirmed until a second reader, given the `file:line` and the proof but not your reasoning, has tried to refute it. Alone, do it and tag it `self-verified`.
- A graph row alone is a candidate. Never write into the audited repo.
- Never propose widening the table to hide a trap, a catch-all that marks unknown events handled, or deleting a state something still reads.
- Whether a final state may reopen, which events matter and what needs history are the owner's decisions: name them and stop.
