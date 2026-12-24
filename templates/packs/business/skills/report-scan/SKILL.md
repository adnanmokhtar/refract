---
name: report-scan
description: "Use when asked to check a report, dashboard, export, statement or KPI, or why two screens show different totals. Finds totals doubled by a join, one figure computed two ways, cancelled rows counted, currencies added together, bad averages, closed periods that change, and days cut in the wrong time zone."
kind: skill
pack: business
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: report-scan

A report is a claim about the business that nobody re-derives by hand. The query runs, a test with three rows passes, and the number is still not the business's number. So first write what each figure means and which zone owns "a day", then compare every query with that.

## Run it

- **About 60 files or fewer, or no Bash:** read them whole, note everything wrong, then put each question to them. "Words" are search terms.
- **Larger:** from the repo root, `OUT=<folder outside the repo> bash <this skill's folder>/scripts/report-scan.sh <server root>...`. Group N feeds §N. Exit 3 (nothing searched) and `BLOCKED` (that group not searched) are never "none found".
- Open one stack page, for the stack you found: `references/typescript.md`, `references/orm.md`, `references/dbt.md`. For business days, also `references/calendar.md`.
- **Write the register first**, `$OUT/metrics.md`: per named figure, its definition and source (`ai/business-rules.md`, `ai/business-domain.md`, a metrics module, else the label people see), every place that computes it, the event that counts it, rows left out, zone, currency; plus one row for the business day. No definition: `UNDECLARED`, which is a gap, not a finding.

## Classes

Answer each at every place it applies, in every service: one hit does not finish a class. **Safe** clears a place. **Proof** names a row of [`proof-oracles.md`](../../../../snippets/proof-oracles.md): grep the number in the `proof-oracles/` folder beside it, never open a whole file.

**§1 RP-1, high: does a join count a parent more than once?** For each sum or count, say what one row of every joined table stands for. Is an order's amount summed after joining its lines, payments or shipments? Words: `join` with `sum(` or `count(`. **Safe:** children grouped before the join; a join on a primary key; counting the child itself. **Proof V469:** two children per parent; the total equals the hand total.

**§2 RP-2, medium: is one figure computed two ways?** Put all places that compute a name side by side: before or after discount, tax, shipping and refunds; rows left out; event; zone; currency. Words: `revenue`, `sales`, `total`. **Safe:** two labels for two figures (gross, net). **Proof V470:** both over the same rows.

**§3 RP-3, medium: are the wrong rows counted?** Cancelled, refunded, test, sandbox, deleted, internal: does the query drop what the definition drops, or does raw SQL skip the model's usual filter? Words: `status`, `is_test`, `deleted_at`. **Safe:** the definition includes them. **Proof V473:** add one row of each kind; the figure does not move.

**§4 RP-4, high: are currencies added together?** Can rows in one sum differ in currency? Words: `sum(amount)` without `currency`. **Safe:** grouped by currency; converted at the rate stored on each row; one currency, written down. **Proof V472:** two currencies in one set.

**§5 RP-5, medium: is a ratio wrong?** Whole numbers divided as whole numbers (`5/2 = 2` in Postgres), a zero or null divisor, an average of averages over unequal groups. Words: `/ count`, `avg(`, `nullif`. **Proof V469:** an odd count, an empty group, unequal groups.

**§6 RP-6, medium: is a money figure ever compared with the books?** For revenue, payouts, balances and commissions, does a test or job match a day with the ledger, the invoices or the provider's export? Words: `reconcil`. Books not in the repo: Unconfirmed, naming them. **Safe:** an estimate labelled as one. **Proof V470:** same day, same total.

**§7 RP-7, medium: does a closed period change later?** Does the query read the current status with `created_at`, or the date of the event that counts? Words: `status =` with `created_at`; `paid_at`, `confirmed_at`. **Safe:** a stamped event date; a figure that says it is "now". **Proof V470:** change a status after the period closes; the figure stays.

**§8 BT-1, medium: do all queries cut a day in the same zone?** List the zone of every day bucket, cutoff, daily limit and payout day, and the declared zone. A bucket with no zone uses the session's. Words: `date_trunc`, `to_char`, `at time zone`, `startOf('day')`. **Safe:** one written UTC day for a business in one zone; an internal axis that prints its zone. **Proof V471:** rows at 23:30 and 00:30 local, and a clock change.

**§9 BT-2, medium: are business days counted with a real calendar?** For due dates, service times and payout days: whose weekend, whose holidays, who keeps the list? Words: `getDay()`, `weekday`, `businessDays`. **Safe:** one helper over a maintained calendar. **Proof V479:** a table per region across a weekend and a holiday.

## Keep or drop

A hit is a finding only when production reaches the line (not a test, seed or finished migration); someone acts on the figure and its definition was read; no other layer stops it; and the proof fired, or you can cite both the rule and the line that breaks it. Else it is **Unconfirmed**, with the check that settles it. Refute each with [`refute-before-report.md`](../../../../snippets/refute-before-report.md) and the cleared cases in [`precedents/business.md`](../../../../snippets/precedents/business.md).

Not graded here (one line each, tagged with the owner, or `owner pack not installed`): slow or unbounded queries (database `query-shape-scan`); another tenant's rows (security `@tenant-isolation-reviewer`); date arithmetic and float money (code-quality `correctness-smell-scan`); a job's own schedule zone (backend `job-lifecycle-scan`); rollup refresh and the SQL that applies the zone (data-engineering `derived-data-scan`); tracking events (product `tracking-plan-scan`). In this pack: books against the provider `ledger-scan` §6, documents `tax-invoice-scan`, statuses `lifecycle-scan`. This page owns the business zone that `pricing-rule-scan` §8 and `tax-invoice-scan` §11 read.

## Report

Per finding: `file:line` · §, `BIZ-` id, severity (lower for an internal chart) · the definition it breaks (or `UNDECLARED`) · the rows used and what came out · the fix in the project's own query or helper.

End with the counts (candidates, findings, unconfirmed, refuted) and **every** §, §1 to §9: `checked (hits → findings)`, `N/A (why)`, `blocked (group)`, `→ owner (n)` or `Live, unreviewed (n)`.

## Stop

- A high or critical row is not confirmed until a second reader, given the `file:line` and the proof but not your reasoning, has tried to refute it. Alone, do it and tag it `self-verified`.
- No verdict on §2 to §8 before the register is written.
- Run test rows only on a scratch database or in a transaction you roll back, never `dbt` or a shared warehouse: else `NOT-RUN`.
- Never propose `DISTINCT` inside a `SUM` (it drops equal amounts), rounding that hides a truncated rate, or new expected rows beside the query change.
- What a figure means and which zone is the business's are the owner's decisions: name them and stop.
