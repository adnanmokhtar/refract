---
name: guardrail-scan
description: "Tells whether anyone would notice a runaway cloud bill: budgets missing, too late or unheard, no anomaly alert, no cost check before merge, test environments with no limit, silences with no end."
kind: skill
pack: finops
allowed-tools: [Read, Grep, Glob, Bash]
---

# guardrail-scan

A budget helps only when it fires before the money is spent and a person hears it. Read each account, each environment and each workflow job apart.

## Run it

`bash <this skill's folder>/scripts/guardrail-scan.sh <root>` (`RUN=<folder outside the repository>` keeps its tables, `DIRS="a b"` narrows; needs the `unit-cost-probe` folder beside it) prints places to read, never findings: an empty group was searched, `NOT-RUN` was not. About 40 files or fewer, or no shell: read every file whole instead and mark classes `checked (manual)`. One row per billing scope (account, project, subscription, or an account a runbook creates): budget, rule types, recipient, anomaly monitor, estimate. One row per non-production environment: quota, end date, night schedule.

`guard.jq` asserts the same on every offline plan the script finds (`SCAN=<folder>` adds yours); with no plan the row is read from the files and marked `static`.

## Classes

(`BG-n` = §n.) AWS, Google Cloud and Azure take budgets as code. **DigitalOcean spend alerts exist only in its control panel** (read 2026-10-19).

- **§1 No budget** (medium; high when the scope has an uncapped autoscaler or a public paid call). Safe: one in another repository or the main account, named by account id. DigitalOcean: a runbook line with the alert, its limit and how to read it back is Hardening; no line is Unconfirmed, opening on the provider or create line.
- **§2 Fires after the money is gone** (medium). Every rule is `ACTUAL`, or at 100 % and above. Google Cloud counts current spend unless `spend_basis` says `FORECASTED_SPEND`.
- **§3 Nobody is told** (medium). Follow budget → topic → subscription → person: a topic with no subscription; `disable_default_iam_recipients = true` with no channel; a no-reply address.
- **§4 No anomaly detection, or only on the total** (medium on AWS): one monitor over the account hides a service that triples; an absolute threshold above any one service's spend never fires. Providers with no such API: `N/A`.
- **§5 Cost not shown before merge** (low; medium when this repository's CI applies on merge). **One row per job**, production and non-production apart. Infracost needs a login or key, and prices AWS, Azure and Google Cloud only: elsewhere `N/A (no supported estimator)`.
- **§6 Non-production with no limit** (medium when billed and always on; blocker when CI can create without end). A namespace with no `ResourceQuota` **or** no `LimitRange`; a preview stack with no end date or destroy job; a floor above zero with no off-hours schedule. Safe: a local `kind` or compose setup; a production floor bought for availability.
- **§7 Silenced with no end** (low; medium when it mutes a cost alert). `amtool silence add` ending months away or re-added by a job; a cost alert commented out; a threshold nobody reaches. Safe: an end within the incident (with no `--duration` it ends after an hour); an inhibit rule with `equal` labels.

Proof by class: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § FinOps, offline: never a billing API, a cloud command, or a cluster (`KUBECONFIG` points at an empty file). What clears a hit: [`precedents/finops.md`](../../../../snippets/precedents/finops.md).

`checkov` and `trivy config` see quotas and limit ranges, not budgets; run Trivy with `--skip-version-check --disable-telemetry`, Checkov with `--skip-download`. Autoscaler maximum and instance class: `iac-cost-scan` (infrastructure).

## Report

One line per place, opening with its full `path:line` (something missing: the line that should have it): class, environment, the quantity with its unit (`<runs> × <replicas> × <calls>`, `GB per month, no end`), fix, proof. **No `$` here:** money is added only by `candidate-pricing`. Settled only in a provider's console: `Unconfirmed`, with that page named. Then **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)` or `blocked (<why>)`. A high row is refuted by someone who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)), or marked `self-verified`.
