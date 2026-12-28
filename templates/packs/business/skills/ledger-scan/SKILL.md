---
name: ledger-scan
description: "Finds unbalanced, editable or repeated postings, drifting balances, payouts nobody matches with the books, money and stock limits nothing enforces, and financial records a deletion or purge erases. Not for how an amount is worked out (pricing-rule-scan)."
kind: skill
pack: business
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: ledger-scan

Right when each entry balances per currency, a posted entry is only ever reversed, one cause posts once, a cached balance equals its entries, and what the law keeps survives every deletion.

**Run** from the repo root: `OUT=<folder outside the repo> bash <this skill's folder>/scripts/ledger-scan.sh <server root>...`. Group N feeds §N; a hit is a candidate. Exit 3 and `BLOCKED` mean not searched, never "none found". Up to about 60 files, or no Bash: read them whole instead.

**First read the schema**, then write `$OUT/ledger-inventory.md`, one row per ledger table: writers, what makes it balance, what makes it immutable, source key, cached balance and its writers, currency. A trigger or engine that covers a table clears §1 and §2 for all its writers.

Ask each at every place it applies, in every service:

| § | Class | Question |
|---|---|---|
| 1 | LG-1 critical | Can any writer commit legs that do not sum to zero per entry *and* currency? |
| 2 | LG-2 high | Can a posted amount, account, currency, direction or date change or vanish? |
| 3 | LG-3 critical | Is there no unique source key on the ledger table itself? A check in code loses to two deliveries at once. |
| 4 | LG-4 medium | Is the cached balance written outside the entry's transaction, or never compared with its entries by a job? |
| 5 | LG-5 high | Does an account or entry mix currencies, or an exchange lack legs on both sides with the fee apart? |
| 6 | LG-6 medium | Is a provider's payout or settlement file never matched, by *amount*, with the books? |
| 7 | LG-7 high | Does a reversal recompute instead of mirroring, or a partial capture post the authorised amount? |
| 8 | FR-1 critical | Does deleting a user or tenant, with its cascades, erase sales records, invoices, payments or entries? |
| 9 | FR-2 high | Does a purge run before the legal period, or use one period for kinds that differ? |
| 10 | FR-3 high | Do permanent rows copy names or emails, or does masking blank the buyer on an issued invoice? |
| 11 | DM-1 critical | Is a limit on money or stock refused by no layer? A conditional update counts only when its row count is checked. |
| 12 | DM-2 high | Does one writer skip that guard: bulk update, raw SQL, admin, import? |

Periods to compare with (cite the authority's own page and date, else Unconfirmed): Germany 10 years for books, 8 for vouchers; UK VAT 6; US tax 3, 6 or 7 by case.

Which writes slip past a guard in your stack, one sheet each: `references/typescript.md`, `references/python.md`, `references/ruby.md`, `references/php.md`, `references/jvm.md`, `references/go-dotnet.md`. In the lockfile: `references/ledger-engines.md`, `references/providers.md`.

## Prove, report

- **Refute** every row by [`refute-before-report.md`](../../../../snippets/refute-before-report.md) (§ 8: who does it) and the settled cases in [`precedents/business.md`](../../../../snippets/precedents/business.md). Its proof is the heading that names its § in [`proof-oracles/`](../../../../snippets/proof-oracles.md) (grep `ledger-scan`). Probe only a scratch database or a transaction you roll back; else `NOT-RUN`. No verdict on §1 to §5 with the schema unread.
- **Per finding:** `file:line` · §, `BIZ-` id, severity · the table or limit · the sequence and what the database accepted · the fix in the project's own posting function or schema. End with the counts and **every** § as `checked (hits → findings)`, `N/A (why)`, `blocked (group)`, `→ owner (n)` or `Live, unreviewed (n)`.
- **Routed, not graded:** races on a balance (security `logic-race-scan`); dedupe and outbox (distributed-systems `messaging-scan`, `dual-write-scan`); cascades, float and personal-data columns (database `schema-integrity-scan`); refund amounts `pricing-rule-scan` §9; issued invoices `tax-invoice-scan` §7.
- **Never propose** editing a posted entry, widening a CHECK, a tolerance in a reconciliation, or a new golden file beside the code change. A retention period, erasure policy or overdraft limit is the owner's decision: name it and stop.
