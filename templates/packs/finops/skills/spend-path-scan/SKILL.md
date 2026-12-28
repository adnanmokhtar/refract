---
name: spend-path-scan
description: "Finds how a paid API (SMS, mail, maps, AI models, carriers) could run up a bill: no total cap, no usage counter, no provider limit, timers that call on every tick, short polling. Not one model call's own limits (llm-gateway-audit)."
kind: skill
pack: finops
allowed-tools: [Read, Grep, Glob, Bash]
---

# spend-path-scan

A loop, an attack or a forgotten timer becomes an invoice. Find every paid service, then every way to reach it.

## Run it

`bash <this skill's folder>/scripts/spend-path-scan.sh <root>` (`RUN=<folder outside the repository>` keeps its tables, `DIRS="a b"` narrows; needs the `unit-cost-probe` folder beside it) prints places to read, never findings: an empty group was searched, `NOT-RUN` was not. About 40 files or fewer, or no shell: read every file whole instead and mark classes `checked (manual)`.

**First the inventory**, one row per paid service: client `path:line`, every route, job, consumer and retry that reaches it, what is billed, whether a tenant is known there. Look by SDK, by host **and by configured URL**: a service behind `*_BASE_URL` has no SDK and no host. Drop the app's own addresses. With the ai-engineering pack, model calls come from its `sites.tsv`.

## Classes

(`PS-1` to `PS-3` = §1 to §3, `FQ-1` to `FQ-3` = §4 to §6.)

- **§1 No total cap** (medium; high when a public or self-serve route reaches it; blocker when there is also no provider cap and no user limit). At least one entry point calls without reading the month's total or a stop switch **first**. **Not a cap:** a limit per user, per tenant, per call or per minute; credits sold to tenants. Check each entry point, language and retry apart; a guard that lets calls through when its own store fails is open. Safe: a provider limit recorded with its value and how to read it (then Hardening).
- **§2 Units not counted** (low; medium when §1 is open too): messages, tokens or lookups, by provider and caller, billed failures included. Latency is not a unit.
- **§3 Provider limit not written down** (low, Unconfirmed at most), or the code retries its "limit reached" error (Anthropic: 429 `enforced_spend_limit_reached`, no `retry-after`; OpenAI: `project_spend_limit_exceeded`; read 2026-10-19).
- **§4 A timer that pays each tick** (medium; high when on every replica): cron, interval, repeatable job, CronJob or KEDA `pollingInterval`, whether or not anything changed. Write `runs a day × replicas × calls a run`: `@Interval(2000)` is 43,200 runs; replicas come from the production overlay. Safe: a target with a fixed price (`contention`, one grouped line), an outbox relay, a lease renewal, one run per fleet under a lock at the pace the data changes.
- **§5 Short polling** (medium). `ReceiveMessage` with no `WaitTimeSeconds`, or 0, bills every empty answer. **A value in the code beats the queue's.** Safe: the queue sets `receive_wait_time_seconds` and the code sets none; a managed trigger polls for you. Fix: 20 seconds in both.
- **§6 A loop with no pause** (medium) around a paid call, its error branch included. Safe: a blocking receive is the pause.

Proof by class: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § FinOps, offline: never a billing API, a cloud command, or a cluster (`KUBECONFIG` points at an empty file). What clears a hit: [`precedents/finops.md`](../../../../snippets/precedents/finops.md).

To another skill: one model call's token cap, loops and usage (`llm-gateway-audit`), limits per user (`logic-race-scan`), retries (`retry-deadline-scan`), a paid call per row (`request-path-scan`).

## Report

One line per place, opening with its full `path:line` (something missing: the line that should have it): class, environment, the quantity with its unit (`<runs> × <replicas> × <calls>`, `GB per month, no end`), fix, proof. **No `$` here:** money is added only by `candidate-pricing`. Settled only in a provider's console: `Unconfirmed`, with that page named. Then **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)` or `blocked (<why>)`. A high row is refuted by someone who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)), or marked `self-verified`.
