---
name: pricing-rule-scan
description: "Finds one amount rounded two ways, mixed units, discounts that change with their order, refunds from today's price or above what was paid, and billing dates that drift. For prices, coupons, commissions, exchange, refunds, subscriptions. Tax: tax-invoice-scan."
kind: skill
pack: business
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: pricing-rule-scan

Right when each kind of amount follows one written rule (which rounding, at which step, on which base, from which date) in every service that touches it.

**Run** from the repo root: `OUT=<folder outside the repo> bash <this skill's folder>/scripts/pricing-rule-scan.sh <server root>...`. Group N feeds §N; a hit is a candidate. Exit 3 and `BLOCKED` mean not searched, never "none found". Up to about 60 files, or no Bash: read them whole instead.

**First write `$OUT/money-policy.md`**, per kind of amount (line, discount, tax, fee, commission, refund, exchange, proration): unit, rounding mode, the step where it rounds, where its decimals come from, and the source: `ai/business-rules.md`, a decision record, the money module, else the library's default at the locked version. None is `UNDECLARED`: a gap, not a finding alone. No verdict before it and the locked versions are read.

Ask each at every place it applies, in every service:

| § | Class | Question |
|---|---|---|
| 1 | MP-1 high | Is one amount rounded by two modes, in the API, a worker, a document or a report? A call with no stated mode takes the library's default, and defaults differ. |
| 2 | MP-2 high | Do a writer and a reader disagree on the unit (cents, percent, fraction, one column holding both)? Is `100` fixed where a 0- or 3-decimal currency is accepted? |
| 3 | MP-3 high | Is a stored amount converted again at a later rate, or by the inverse, instead of keeping rate, time and source? |
| 4 | PR-1 high | Can the order of discounts change the total, or take it below zero? |
| 5 | PR-2 high | Does a refund, credit, invoice or recalculation read today's catalogue instead of the price, tax rate and discount share on the line? |
| 6 | PR-3 medium | Is a threshold tested on the wrong subtotal, or not again after a change and at order time? |
| 7 | PR-4 medium | Is a fixed discount, gift card or credit used without comparing currencies? |
| 8 | PR-5 medium | Does an offer end at the wrong instant or zone, or go unchecked when the order is placed? |
| 9 | PR-6 high | Can refunds pass the paid share, on some path (card, store credit, wallet) that does not read earlier refunds in the same transaction? A provider bounds only its own path. |
| 10 | BL-1 high | Is a plan change prorated by hand? |
| 11 | BL-2 high | Is the next date counted from the last period's end instead of the anchor, or does the date call overflow a short month? |
| 12 | BL-3 medium | Is an instant in two periods, or none? Start in, end out. |
| 13 | BL-4 medium | Is usage that arrives after the close lost or billed twice? |

Default rounding and month arithmetic, by stack: `references/typescript.md`, `references/python.md`, `references/ruby.md`, `references/php.md`, `references/jvm.md`, `references/go.md`, `references/dotnet.md`; billing platforms: `references/providers.md`. Python and .NET round ties to even; decimal.js and Postgres `round(numeric)` do not.

## Prove, report

- **Refute** every row by [`refute-before-report.md`](../../../../snippets/refute-before-report.md) (§ 8: who does it) and the settled cases in [`precedents/business.md`](../../../../snippets/precedents/business.md). Its proof is the heading that names its § in [`proof-oracles/`](../../../../snippets/proof-oracles.md) (grep `pricing-rule-scan`). The ties for §1: `1.005`, `2.675`, `-2.5`.
- **Per finding:** `file:line` · §, `BIZ-` id, severity · the policy row it breaks (or `UNDECLARED`) · the input and what came out · the fix in the project's own money module. End with the counts and **every** § as `checked (hits → findings)`, `N/A (why)`, `blocked (group)`, `→ owner (n)` or `Live, unreviewed (n)`.
- **Routed, not graded:** float arithmetic (code-quality `correctness-smell-scan` §4, which reads the policy); numbers on the wire (backend `wire-format-scan`); a price or quantity the client sets, coupon races, repeated charges (security `logic-race-scan`); float columns (database `schema-integrity-scan`). In this pack: tax `tax-invoice-scan`, postings `ledger-scan`, the business zone `report-scan` §8.
- **Never propose** comparing money with a tolerance, a new golden file beside the code change, or rebuilding the provider's proration. A rounding mode, discount order, refund policy or billing anchor is the owner's decision: name it and stop.
