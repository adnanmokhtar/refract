---
name: report-scan
description: "Finds why two screens show different totals: a join that doubles rows, one figure computed two ways, wrong rows counted, currencies added together, closed periods that change, days cut in the wrong time zone. For reports, dashboards, exports, statements."
kind: skill
pack: business
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: report-scan

Right when each named figure has one meaning, every place that shows it computes that, and last month's number stays last month's.

**Run** from the repo root: `OUT=<folder outside the repo> bash <this skill's folder>/scripts/report-scan.sh <server root>...`. Group N feeds §N; a hit is a candidate. Exit 3 and `BLOCKED` mean not searched, never "none found". Up to about 60 files, or no Bash: read them whole instead.

**First write `$OUT/metrics.md`**, one row per named figure: its definition and source (`ai/business-rules.md`, `ai/business-domain.md`, a metrics module, else the label people see), every place that computes it, the event that counts it, rows left out, zone, currency; plus one row for the business day. No definition is `UNDECLARED`: a gap, not a finding. No verdict on §2 to §8 before it exists.

Ask each at every place it applies, in every service:

| § | Class | Question |
|---|---|---|
| 1 | RP-1 high | Is a parent's amount summed after a join to its children? |
| 2 | RP-2 medium | Is one name computed two ways (discount, tax, shipping, refunds, rows, event, zone, currency)? |
| 3 | RP-3 medium | Are cancelled, test, deleted or internal rows counted against the definition, or does raw SQL skip the model's usual filter? |
| 4 | RP-4 high | Can rows in one sum differ in currency? |
| 5 | RP-5 medium | Does a ratio divide integers (`5/2 = 2` in Postgres), divide by zero, or average averages? |
| 6 | RP-6 medium | Is a money figure never compared, by a test or a job, with the ledger, the invoices or the provider's export? |
| 7 | RP-7 medium | Does a closed period change, because the query reads today's status with the creation date? |
| 8 | BT-1 medium | Is a day bucket, cutoff, daily limit or payout day cut in another zone than the declared one? No zone means the session's. |
| 9 | BT-2 medium | Are business days counted with somebody else's weekend, or with no kept holiday list (a maintained library, the provider's settlement calendar, a table somebody edits)? |

Aggregates and safe shapes by tool: `references/typescript.md`, `references/orm.md`, `references/dbt.md`.

## Prove, report

- **Refute** every row by [`refute-before-report.md`](../../../../snippets/refute-before-report.md) (§ 8: who does it) and the settled cases in [`precedents/business.md`](../../../../snippets/precedents/business.md). Its proof is the heading that names its § in [`proof-oracles/`](../../../../snippets/proof-oracles.md) (grep `report-scan`). Test rows go only in a scratch database or a transaction you roll back; never run `dbt` or a shared warehouse: else `NOT-RUN`. Books outside the repo: Unconfirmed, naming them.
- **Per finding:** `file:line` · §, `BIZ-` id, severity (lower for an internal chart) · the definition it breaks (or `UNDECLARED`) · the rows used and what came out · the fix in the project's own query or helper. End with the counts and **every** § as `checked (hits → findings)`, `N/A (why)`, `blocked (group)`, `→ owner (n)` or `Live, unreviewed (n)`.
- **Routed, not graded:** slow queries (database `query-shape-scan`); another tenant's rows (security); date arithmetic and float money (code-quality `correctness-smell-scan`); a job's own zone (backend `job-lifecycle-scan`); rollup refresh (data-engineering `derived-data-scan`); tracking events (product `tracking-plan-scan`). In this pack: books against the provider `ledger-scan` §6. This page owns the business zone that `pricing-rule-scan` §8 and `tax-invoice-scan` §11 read.
- **Never propose** `DISTINCT` inside a `SUM` (it drops equal amounts), rounding that hides a truncated rate, or new expected rows beside the query change. What a figure means and which zone is the business's are the owner's decisions: name them and stop.
