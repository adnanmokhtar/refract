---
name: ledger-scan
description: "Use when asked to check a ledger, wallet, journal, balances, payouts or stock limits, or what deleting a user or purging data erases. Finds unbalanced, editable or repeated postings, drifting balances, missing reconciliation, erased financial records and unguarded limits."
kind: skill
pack: business
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: ledger-scan

In a ledger the entries are the truth, not the code: each entry balances per currency, a posted entry is only reversed, one cause posts once, a cached balance equals the sum of its entries. A control in the database beats one in code: every writer meets it.

## Run it

- **About 60 files or fewer, or no Bash:** read them whole, note everything wrong, then put each question to them. "Words" are search terms.
- **Larger:** from the repo root, `OUT=<folder outside the repo> bash <this skill's folder>/scripts/ledger-scan.sh <server root>...`. Group N feeds §N. Exit 3 (nothing searched) and `BLOCKED` (that group not searched) are never "none found".
- Open one stack page, for the stack you found: `references/typescript.md`, `references/python.md`, `references/ruby.md`, `references/php.md`, `references/jvm.md`, `references/go-dotnet.md`. When one is in the lockfile, also `references/ledger-engines.md` or `references/providers.md`.
- **Read the schema first** (migrations, or database `schema-map.py`). Write `$OUT/ledger-inventory.md`, one row per ledger table: writers, what makes it balance, what makes it immutable, unique source key, cached balance and its writers, currency. A trigger or engine covering a table clears §1 and §2 for all its writers.

## Classes

Answer each at every place it applies, in every service: one hit does not finish a class. **Safe** clears a place. **Proof** names a row of [`proof-oracles.md`](../../../../snippets/proof-oracles.md): grep the number in the `proof-oracles/` folder beside it, never open a whole file.

**§1 LG-1, critical: can an unbalanced entry commit?** For every writer of the line table: two or more legs, summed per entry *and* currency? Can a raw insert, backfill or second service skip the check? Words: `insert`, `create(…Entry`, `assertBalanced`. **Safe:** a deferred trigger that sums at commit; a ledger engine. **Proof V463:** one leg by SQL; commit refuses.

**§2 LG-2, high: can a posted entry change or vanish?** Update or delete of amount, account, currency, direction or date; soft delete; `updated_at`. Words: `nativeUpdate`, `paranoid`. **Safe:** notes, `reconciled_at`, export stamps; pending rows; a trigger or grant that refuses. **Proof V464:** refuse UPDATE and DELETE on a test database; the suite stays green.

**§3 LG-3, critical: can one cause post twice?** Name what identifies the cause (event, refund, order and leg). Find-then-insert loses to two deliveries at once. Words: `idempotency`, `source_id`, `on conflict`, `unique`. **Safe:** a unique key on the ledger table itself, written in the posting transaction. **Proof V465:** deliver one event N times, also together.

**§4 LG-4, medium: can the cached balance drift unseen?** Is each cache write in the entry's transaction, and does a job compare the two? Words: `balance =`, `increment`, `drift`. **Safe:** both, or a balance kept by a trigger. **Proof V466:** cache equals the sum of entries; a crash between writes is noticed.

**§5 LG-5, high: do currencies mix?** Is currency fixed per account and compared with each entry? Does a transfer between currencies post legs on both sides, the fee apart? Words: `from_currency`, `currency`. **Safe:** one account per currency. **Proof V463:** sums per currency are zero after an exchange.

**§6 LG-6, medium: is each provider's money compared with the books?** For each provider, does a job read its payouts or settlement file and match *amounts*? Words: `reconcil`, `payout`, `settlement`. **Safe:** done in a named outside tool. **Proof V467:** one day's export matches every row.

**§7 LG-7, high: does a reversal mirror the original?** Refund, void, dispute, correction: same legs and rounding, opposite direction, or recomputed? Does a partial capture post what was captured? Words: `reverse`, `void`, `refund`, `amount_received`. **Proof V477:** charge, partial refunds, full refund: every account nets to zero.

**§8 FR-1, critical: does a deletion erase financial records?** Follow each customer or tenant deletion, with cascades, to orders, invoices, payments, entries. Words: `deleteAccount`, `erase`, `offboard`, `drop schema`. **Safe:** records kept with the person masked; archived first; unissued drafts. **Proof V468:** delete a seeded user and tenant; the records remain.

**§9 FR-2, high: is a purge too early?** Which period, for which kind of record? Cite the authority's own page and date (Germany: 10 years for books, 8 for vouchers; UK VAT: 6; US tax: 3, 6 or 7 by case). Nothing cited: Unconfirmed. One period for kinds with different minimums is a finding. Words: `retention`, `purge`, `older_than`. **Proof V468:** aged rows inside the period survive the job.

**§10 FR-3, high: is personal data stuck in permanent rows?** Do entries copy names or emails instead of a party id? Does masking blank the buyer on an issued invoice? Words: `memo`, `email`, `anonymi`. **Safe:** the invoice keeps the legally required buyer data and the rest is erasable. **Proof V468.**

**§11 DM-1, critical: is a limit enforced anywhere?** For each limit in the register, `ai/business-rules.md` or `ai/business-domain.md` (stock not below zero, balance within limit, parts equal the total), name the layer that refuses: CHECK, trigger, guard in the model, conditional update with its row count checked. None is the finding. No register: list them from the schema. **Safe:** clearing and receivable accounts may go negative. **Proof V481.**

**§12 DM-2, high: does one writer skip the guard?** List every writer of the column: services, bulk updates, raw SQL, admin, imports. **Safe:** a database constraint covers them all. **Proof V481:** the breaking write through each writer.

## Keep or drop

A hit is a finding only when production reaches the line (not a test, seed or finished migration); the schema was read; no other layer stops it; and the proof fired, or you can cite both the rule and the line that breaks it. Else it is **Unconfirmed**, with the check that settles it. Refute each with [`refute-before-report.md`](../../../../snippets/refute-before-report.md) and the cleared cases in [`precedents/business.md`](../../../../snippets/precedents/business.md).

Not graded here (one line each, tagged with the owner, or `owner pack not installed`): races on a balance or limit (security `logic-race-scan`); consumer dedupe and outbox (distributed-systems `messaging-scan`, `dual-write-scan`); `ON DELETE CASCADE`, float columns and personal-data columns (database `schema-integrity-scan`); float arithmetic (code-quality). In this pack: refund amounts `pricing-rule-scan` §9, issued invoices `tax-invoice-scan` §7, reports against books `report-scan` §6, statuses `lifecycle-scan`.

## Report

Per finding: `file:line` · §, `BIZ-` id, severity · the table or limit it breaks · the sequence and what the database accepted · the fix in the project's own posting function or schema.

End with the counts (candidates, findings, unconfirmed, refuted) and **every** §, §1 to §12: `checked (hits → findings)`, `N/A (why)`, `blocked (group)`, `→ owner (n)` or `Live, unreviewed (n)`.

## Stop

- A high or critical row is not confirmed until a second reader, given the `file:line` and the proof but not your reasoning, has tried to refute it. Alone, do it and tag it `self-verified`.
- No verdict on §1 to §5 with the schema unread.
- Probe only a scratch database or a transaction you roll back; else `NOT-RUN`.
- Never propose editing posted entries, widening a CHECK, a tolerance in a reconciliation, or a new golden file beside the code change.
- A retention period, erasure policy or overdraft limit is the owner's decision: name it and stop.
