---
name: pricing-rule-scan
description: "Use when asked to check prices, rounding, discounts, coupons, commissions, currency conversion, refunds, subscriptions or usage billing. Finds two rounding rules for one amount, mixed units, discounts that change with their order, refunds from today's price or above what was paid, and billing dates that drift."
kind: skill
pack: business
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: pricing-rule-scan

A price is a rule before it is a number: which rounding, at which step, on which base, from which date. When nobody wrote the rule, two places each choose one, and the cent leaks at a tie, a second coupon, a partial refund or a month end.

## Run it

- **About 60 files or fewer, or no Bash:** read them whole, note everything wrong, then put each question to them. "Words" are search terms.
- **Larger:** from the repo root, `OUT=<folder outside the repo> bash <this skill's folder>/scripts/pricing-rule-scan.sh <server root>...`. Group N feeds §N. Exit 3 (nothing searched) and `BLOCKED` (that group not searched) are never "none found".
- Open one stack page, for the stack you found: `references/typescript.md`, `references/python.md`, `references/ruby.md`, `references/php.md`, `references/jvm.md`, `references/go.md`, `references/dotnet.md`. For subscriptions, also `references/providers.md`.
- **Write the money policy first**, `$OUT/money-policy.md`: per kind of amount (line, discount, tax, fee, commission, refund, exchange, proration) its unit, rounding mode, the step where it rounds, where its decimal places come from, and the source: `ai/business-rules.md`, a decision record, the one money module, else the library's default at the locked version. None: `UNDECLARED`, which is a gap, not a finding alone.

## Classes

Answer each at every place it applies, in every service: one hit does not finish a class. **Safe** clears a place. **Proof** names a row of [`proof-oracles.md`](../../../../snippets/proof-oracles.md): grep the number in the `proof-oracles/` folder beside it, never open a whole file.

**§1 MP-1, high: is one amount rounded two ways?** Find every module that rounds it: API, worker, document, report. Does each call state its mode or take a default? Defaults differ: Python and .NET round ties to even; decimal.js and Postgres `round(numeric)` do not. Words: `round`, `toFixed`, `quantize`, `toDecimalPlaces`. **Safe:** one module with a written mode, any mode; rounding only for display. **Proof V450:** ties (`1.005`, `2.675`, `-2.5`) through every path.

**§2 MP-2, high: do writer and reader agree on the unit?** List all writers and readers of the column, payload or setting: cents or whole, percent or fraction, one column holding both by type. Is `100` fixed where a currency with 0 or 3 decimals is accepted? Words: `* 100`, `/ 100`, `Minor`, `bps`, `rate`. **Safe:** one unit per column; one 2-decimal currency, written down. **Proof V451:** write each unit, read it everywhere.

**§3 MP-3, high: is the exchange rate kept?** Is a stored amount converted again at a later rate, or by the inverse? Words: `convert(`, `fx`, `exchangeRate`. **Safe:** rate, time and source stored with the amount. **Proof V452:** change the rate; the booked amount stays.

**§4 PR-1, high: does coupon order change the total?** Does the order come from the request? Percent of list price or of the running total? A floor at zero? Words: `coupons`, `discount`, `percent`, `Math.max(0`. **Safe:** a declared order with a floor. **Proof V453:** shuffle the coupons; `0 ≤ total ≤ full price`.

**§5 PR-2, high: does an old order read today's price?** Do refund, credit, invoice and recalculation read the line, or the live catalogue? Words: `product.price`, `unitPrice`. **Safe:** price, currency, tax rate and discount share on the line; analytics that want current prices. **Proof V454:** order, change the price, refund.

**§6 PR-3, medium: is a threshold tested on the right subtotal?** Before or after discount, tax and shipping, and again after each cart change and at order time? Words: `FREE_SHIPPING`, `minOrder`, `subtotal >=`. **Proof V453.**

**§7 PR-4, medium: is a fixed amount used in another currency?** Does the coupon, gift card or credit carry a currency, compared with the order's? Words: `amountOff`, `giftCard`, `credit`. **Safe:** one currency, written down. **Proof V453.**

**§8 PR-5, medium: does an offer end at the right moment?** Date only or an instant, whose zone, last day included, checked again when the order is placed? Words: `expiresAt`, `validUntil`. **Proof V453:** one minute before and after the end.

**§9 PR-6, high: can refunds exceed what was paid?** Is the share net of the discount the line absorbed, and does every path (card, store credit, wallet) read earlier refunds in the same transaction? Words: `refund`, `refundedAmount`. A provider bounds only its own path. **Proof V477:** partial refunds, then full: never above the amount captured.

**§10 BL-1, high: is a plan change prorated by hand?** Which day count, which rounding, are credit and charge netted? Words: `daysLeft`, `/ 30`, `prorat`. **Safe:** the billing provider does it. **Proof V455:** change on day 1, 15 and the last.

**§11 BL-2, high: does the billing date drift?** Is the next date counted from the first anchor or the last period's end, and does the date call clamp or overflow? Words: `setMonth`, `addMonths`, `AddDate`. **Safe:** anchor plus n months. **Proof V456:** from 31 January, 13 months.

**§12 BL-3, medium: is an instant in two periods, or none?** Words: `endOf`, `periodEnd`, `between`. **Safe:** start included, end excluded, end equals next start. **Proof V456:** periods tile the timeline.

**§13 BL-4, medium: is usage lost or billed twice?** Which timestamp and zone place it, and what happens to an event after the close? Words: `usage`, `meter`. **Proof V455:** one late event, one at 23:59.

## Keep or drop

A hit is a finding only when production reaches the line (not a test, seed or finished migration); library versions came from the lockfile; no other layer stops it; and the proof fired, or you can cite both the rule and the line that breaks it. Else it is **Unconfirmed**, with the check that settles it. Refute each with [`refute-before-report.md`](../../../../snippets/refute-before-report.md) and the cleared cases in [`precedents/business.md`](../../../../snippets/precedents/business.md).

Not graded here (one line each, tagged with the owner, or `owner pack not installed`): float arithmetic on money (code-quality `correctness-smell-scan` §4, which reads the policy); numbers changed on the wire (backend `wire-format-scan`); a price or quantity the client sets, coupon and balance races, repeated charges (security `logic-race-scan`; a field the server recomputes is safe); float columns (database `schema-integrity-scan`). In this pack: tax `tax-invoice-scan`, postings `ledger-scan`, the business zone `report-scan` §8.

## Report

Per finding: `file:line` · §, `BIZ-` id, severity · the policy row it breaks (or `UNDECLARED`) · the input and what came out · the fix in the project's own money module.

End with the counts (candidates, findings, unconfirmed, refuted) and **every** §, §1 to §13: `checked (hits → findings)`, `N/A (why)`, `blocked (group)`, `→ owner (n)` or `Live, unreviewed (n)`.

## Stop

- A high or critical row is not confirmed until a second reader, given the `file:line` and the proof but not your reasoning, has tried to refute it. Alone, do it and tag it `self-verified`.
- No verdict before the policy and the locked versions are read.
- Never propose comparing money with a tolerance, a new golden file beside the code change, or rebuilding the provider's proration.
- A rounding mode, discount order, refund policy or billing anchor is the owner's decision: name it and stop.
