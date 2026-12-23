---
name: candidate-pricing
description: "Use when asked what cost findings are worth in money, or whether prices written in docs can be trusted. Prices each quantity from a bill line or a dated provider page, else says unpriced; finds money figures with no date or source."
kind: skill
pack: finops
allowed-tools: [Read, Grep, Glob, Bash]
---

# candidate-pricing

Other detectors give a quantity and what it is billed on. This skill gives it a size, or says honestly that it has none. It never searches for their findings again.

## Run it

`bash <this skill's folder>/scripts/candidate-pricing.sh <root>`: earlier reports with rows to price, fixed-price shapes, money figures in docs with `dated` or `UNDATED`. It needs the `unit-cost-probe` folder beside it (shared script and `bill-lane.py`). `DIRS="a b"` narrows the search. **No shell, or a small repository:** read the docs, ADRs and `ai/` runbooks whole, mark it `checked (manual)`.

## §0 The rows

Take each row from its owner's report or run: its place, quantity, unit and severity stay as they are.

| Owner | Rows |
|---|---|
| this pack's detectors | calls a day, GB a month, bytes |
| infrastructure `iac-cost-scan`, `k8s-availability-scan` | NAT, zones, disks, instances, log retention, autoscaler maximum × requests |
| observability `metric-hygiene-scan`, `log-signal-scan`, `trace-propagation-scan`, `telemetry-config-scan` | series, GB, spans |
| performance `caching-scan`, `request-path-scan` · distributed-systems `retry-deadline-scan` | bytes, calls, the retry multiplier |
| ai-engineering `llm-gateway-audit` | tokens by model |
| database `connection-config-scan` · data-engineering `warehouse-scan-audit` | the tier forced, bytes scanned |

An owner not installed: `N/A (owner pack <x> not installed)`, never `checked`.

## §1 Fixed price first

A store with a size (`--size db-s-…`, `instance_class`, `tier`), a self-hosted backend on a capped disk, a node pool at its maximum, capacity under a commitment: more use costs nothing more. The row becomes `contention (<what>, <size>)`. It is money again when storage or nodes grow by themselves, or when the row is the tier itself. Under a commitment a cut can raise the bill.

## §2 The price, in this order

1. **A bill line.** With `--export`: `bill-lane.py columns` first (which cost column), then the rows of that resource or SKU. Price = cost ÷ quantity. Cite the resource or SKU, the period and the column.
2. **A provider page opened in this run:** address, region, date, "list price". It sizes a risk (`up to …`), never a saving.
3. **Infracost**, only as a second opinion when the person is already logged in; AWS, Azure and Google Cloud only; printed beside the row, not in the money column. No login: `NOT-RUN`; do not ask for one.
4. **Otherwise** `unpriced (needs <a> or <b>)`. The quantity stays.

Never from memory, a runbook, a README or an estimator's total.

## §3 The sum

Show `quantity × unit price`. A saving is never more than its line. Say which way a change of retention, tier or commitment moves the bill. A month is 730 hours, or the bill's own period. Never add two currencies.

## Classes

**§4 Money with no date or source** (PX-1, low; Hardening in a historical note). A price or monthly cost in a runbook, ADR or doc, per message, call or GB too, with no as-of date, page or bill line in the same paragraph or table row (read the table's caption as well). Prices move and the figure gets quoted for years. → add the source and date after reading it again; never "correct" the figure from memory. V589

## Prove it

The script marks the line `UNDATED` today and `dated` after the fix (V589). Every `$` in your own report passes the same check. Recipes: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § FinOps; what clears a hit: [`precedents/finops.md`](../../../../snippets/precedents/finops.md).

## Report

`<path:line> · <owner, class> · <quantity × unit> · <size>: measured | derived | contention | UNKNOWN: needs <metric> · <source>`, then `priced <p> of <f> fired`. Each PX-1 on its own line, opening with its full `path:line`. Coverage lines: `Pricing checked (n rows)`, `PX-1 checked (k figures → m undated)` or `blocked (<why>)`. High rows are refuted by someone who did not find them ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)), or marked `self-verified`.
