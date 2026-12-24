---
name: guardrail-scan
description: "Use when asked whether anyone would notice a runaway cloud bill, or to review budgets, spend alerts and limits on test environments. Finds a budget missing, too late or unheard, no anomaly alert, no cost check before merge, silences with no end."
kind: skill
pack: finops
allowed-tools: [Read, Grep, Glob, Bash]
---

# guardrail-scan

A budget helps only when it fires before the money is spent and a person hears it. Read each account, each environment and each workflow job apart.

## Run it

`bash <this skill's folder>/scripts/guardrail-scan.sh <root>`. Each `== §…` line opens a group of places to read, not findings. Nothing under it: searched and empty. `NOT-RUN`: not searched. It needs the `unit-cost-probe` folder beside it (shared script). `RUN=<folder outside the repository>` keeps the tables, `DIRS="a b"` narrows the search.

**About 40 files or fewer, or no shell:** read every file whole, put each class to it, mark it `checked (manual)`. One row per billing scope (account, project, subscription, or an account a runbook creates): its budget, rule types, recipient, anomaly monitor, estimate. One row per non-production environment: quota, end date, night schedule.

## Classes

(`BG-n` = §n.) Which provider: `provider` blocks, templates, `Pulumi.yaml`, create lines in runbooks. AWS, Google Cloud and Azure take budgets as code. DigitalOcean spend alerts exist only in its control panel (read 2026-10-19).

**§1 No budget** (medium; high when the scope has an uncapped autoscaler or a public paid call). A deployed account or project with no budget resource. Safe: one in another repository or the main account, named by account id. DigitalOcean: a runbook line with the alert, its limit and how to read it back is Hardening; no line is Unconfirmed, opening on the provider or create line. → a budget per scope, in the shared module. V570

**§2 Fires after the money is gone** (medium). Every rule is `ACTUAL`, or at 100 % and above. Google Cloud counts current spend unless `spend_basis` says `FORECASTED_SPEND`. → a forecast rule below 100 % beside it. V570

**§3 Nobody is told** (medium). No `notification` block; a topic with no subscription; `disable_default_iam_recipients = true` with no channel; a no-reply address. Follow budget → topic → subscription → person. → the team's existing alert route. V570

**§4 No anomaly detection, or only on the total** (medium on AWS). One monitor over the account hides a service that triples. An absolute threshold above any one service's spend never fires. Providers with no such API: `N/A`. → a monitor per service, a relative threshold. V571

**§5 Cost not shown before merge** (low; medium when this repository's CI applies on merge). A job runs plan or apply and shows no cost. **One row per job**, production and non-production apart. Infracost needs a login or key, and prices AWS, Azure and Google Cloud only: elsewhere `N/A (no supported estimator)`. → an estimate step on the same paths. V572

**§6 Non-production with no limit** (medium when billed and always on; blocker when CI can create without end). A namespace with no `ResourceQuota` or no `LimitRange`; a preview stack with no end date or no destroy job; a floor above zero with no off-hours schedule. Safe: a local `kind` or compose setup; a production floor bought for availability. → quota, limit range, end date, schedule. V573

**§7 Silenced with no end** (low; medium when it mutes a cost alert). `amtool silence add` with an end months away, or re-added by a job; a cost alert or budget commented out; a threshold nobody reaches. Safe: a silence that ends within the incident (with no `--duration` it ends after an hour); an inhibit rule with `equal` labels. → a real end date; the alert back. V574

## Prove it

Assert on an offline plan: `guard.jq` (run by the script on every plan it finds; `SCAN=<folder>` adds yours) prints the budget with no forecast rule, no listener or no topic subscription (V570, V571). Give the non-production policy a manifest over the quota: it must be refused (V573). With no plan, the row is read from the files and marked `static`. Recipes: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § FinOps. Everything runs offline: never a billing API, a cloud command, or a cluster (`KUBECONFIG` points at an empty file). What clears a hit: [`precedents/finops.md`](../../../../snippets/precedents/finops.md).

Tools, when present: `checkov` and `trivy config` see quotas and limit ranges, not budgets; run Trivy with `--skip-version-check --disable-telemetry`, Checkov with `--skip-download`. To another skill: autoscaler maximum, instance class (`iac-cost-scan`, infrastructure).

## Report

One line per place, opening with its full `path:line`: class, environment, the quantity with its unit (`<runs> × <replicas> × <calls>`, `GB per month, no end`), the fix, the proof. **No `$` here:** money is added only by `candidate-pricing`. Something missing opens on the line that should have it. Settled only in a provider's console: `Unconfirmed`, with that page named. Then one coverage line for **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)` or `blocked (<why>)`. A high row is refuted by someone who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)), or marked `self-verified`.
