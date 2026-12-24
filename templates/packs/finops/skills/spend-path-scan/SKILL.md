---
name: spend-path-scan
description: "Use when asked whether a paid API (SMS, mail, maps, AI models, carriers) could run up a bill, or to review polling and scheduled calls. Finds no total cap, no usage counter, no provider limit, timers that call on every tick, short polling."
kind: skill
pack: finops
allowed-tools: [Read, Grep, Glob, Bash]
---

# spend-path-scan

A paid call has a price per message, token or lookup, so a loop, an attack or a forgotten timer becomes an invoice. Find every paid service, then every way to reach it.

## Run it

`bash <this skill's folder>/scripts/spend-path-scan.sh <root>`. Each `== §…` line opens a group of places to read, not findings. Nothing under it: searched and empty. `NOT-RUN`: not searched. It needs the `unit-cost-probe` folder beside it (shared script). `RUN=<folder outside the repository>` keeps the tables, `DIRS="a b"` narrows the search.

**About 40 files or fewer, or no shell:** read every file whole, put each class to it, mark it `checked (manual)`. **First the inventory**, one row per paid service: client `path:line`, every route, job, consumer and retry that reaches it, what is billed, whether a tenant is known there. Look by SDK, by host **and by configured URL**: a service behind `*_BASE_URL` has no SDK and no host. Drop the app's own addresses. With the ai-engineering pack, model calls come from its `sites.tsv`.

## Classes

(`PS-1` to `PS-3` = §1 to §3, `FQ-1` to `FQ-3` = §4 to §6.)

**§1 No total cap** (medium; high when a public or self-serve route reaches it; blocker when there is also no provider cap and no user limit). At least one entry point calls without reading the month's total or a stop switch **first**. Not a cap: a limit per user, per tenant, per call or per minute; credits sold to tenants. Check each entry point, each language and each retry apart; a guard that lets calls through when its own store fails is open. Safe: a provider limit recorded with its value and how to read it (then Hardening). → the total read before the call in the one wrapper, an alert at the cap. V578

**§2 Units not counted** (low; medium when §1 is open too). No counter of messages, tokens or lookups at the wrapper, or one with no provider or caller on it, or one that skips failures the provider bills. Latency is not a unit. → a counter after each billed answer. V579

**§3 Provider limit not written down** (low, Unconfirmed at most). No runbook or ADR names the limit, its value and where to read it. The code retries the "limit reached" error (Anthropic: 429 `enforced_spend_limit_reached`, no `retry-after`; OpenAI: `project_spend_limit_exceeded`; read 2026-10-19). → write it down; make the error final. V580

**§4 A timer that pays each tick** (medium; high when on every replica). A cron, interval, repeatable job, CronJob or KEDA `pollingInterval` that reaches a paid call whether or not anything changed. Write `runs a day × replicas × calls a run`: `@Interval(2000)` is 43,200 runs; replicas come from the production overlay. Safe: a target with a fixed price (that is `contention`, one grouped line), an outbox relay, a lease renewal, one run per fleet under a lock at the pace the data changes. → a webhook with a slow check, or "anything new?" first. V581

**§5 Short polling** (medium). `ReceiveMessage` with no `WaitTimeSeconds`, or 0, bills every empty answer. A value in the code beats the queue's. Safe: the queue sets `receive_wait_time_seconds` and the code sets none; a managed trigger polls for you. → 20 seconds in both. V582

**§6 A loop with no pause** (medium). `while (true)` around a paid call, or an error branch that continues at once. Safe: a blocking receive inside is the pause. → a delay that grows, with a limit. V581

## Prove it

Stub the provider. Put the month's total at the cap and send one more request through **each** entry point: zero calls and one alert (V578). Send N, one of them failing after billing: the counter says N (V579). Fake timers for one simulated hour: calls × replicas stay under the declared number (V581). Every receive carries a wait of 1 or more (V582). Recipes: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § FinOps. Everything runs offline: never a billing API, a cloud command, or a cluster (`KUBECONFIG` points at an empty file). What clears a hit: [`precedents/finops.md`](../../../../snippets/precedents/finops.md).

To another skill: one model call's token cap, loops and usage (`llm-gateway-audit`), limits per user (`logic-race-scan`), retries (`retry-deadline-scan`), a paid call per row (`request-path-scan`).

## Report

One line per place, opening with its full `path:line`: class, environment, the quantity with its unit (`<runs> × <replicas> × <calls>`, `GB per month, no end`), the fix, the proof. **No `$` here:** money is added only by `candidate-pricing`. Something missing opens on the line that should have it. Settled only in a provider's console: `Unconfirmed`, with that page named. Then one coverage line for **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)` or `blocked (<why>)`. A high row is refuted by someone who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)), or marked `self-verified`.
