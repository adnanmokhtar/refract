---
name: allocation-scan
description: "Finds cloud spend with no owner in infrastructure code: resources missing the policy's team or environment tag, wrong or drifting values, pods with no labels, and resources a runbook creates untagged. Not the share in money (/audit-cost-attribution)."
kind: skill
pack: finops
allowed-tools: [Read, Grep, Glob, Bash]
---

# allocation-scan

The policy says which keys and values count; read what the code really stamps, after defaults and modules.

## Run it

`bash <this skill's folder>/scripts/allocation-scan.sh <root>` (`RUN=<folder outside the repository>` keeps its tables, `DIRS="a b"` narrows; needs the `unit-cost-probe` folder beside it) prints places to read, never findings: an empty group was searched, `NOT-RUN` was not. About 40 files or fewer, or no shell: read every file whole instead and mark classes `checked (manual)`.

Find the policy first (`ai/finops/attribution.md`, a tag policy file, a lint rule). **No policy: every class is `blocked (no allocation policy)`**; never invent keys. `REQ='["team","env"]' ALLOWED='{"env":["prod"]}' SCAN=<folder>` makes the script walk each plan (`tags.jq`) and each `render-<env>.json` (`labels.jq`; kustomize or Helm output as JSON): a missing key or wrong value prints.

## Classes

(`TG-n` = §n.) Low each; medium when a whole root or module has the gap: then one row, on the module or provider line.

- **§1 A key is missing.** AWS `default_tags` cover the types in that root except `aws_autoscaling_group`, which needs its own `tag` blocks with `propagate_at_launch`; each `provider` block and alias needs its own. DigitalOcean has no default: droplets, volumes, clusters, node pools and databases take `tags`; Spaces buckets and load balancers do not (read 2026-10-19).
- **§2 A wrong value or a second spelling** counts as untagged on the bill: `production` for `prod`, `Team` and `team`. Google Cloud keys are lower case only. Overlays and transformers too. No value list in the policy: `blocked`.
- **§3 Pods and namespaces with no label** (Hardening when one product owns the cluster). Cost tools read the **pod template** and the namespace; a label on the Deployment does not reach the pod. CronJobs keep theirs at `spec.jobTemplate.spec.template`. Safe: a `labels` transformer with `includeTemplates: true`, or the chart's `podLabels`.
- **§4 Made by hand, untagged.** A create line in a runbook or script (`doctl`, `gcloud`, `az`, `hcloud`, `aws`) with no tag, label or project flag; read continued lines too. Which of tag or project does the provider's invoice group by?

Proof by class: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § FinOps, offline: never a billing API, a cloud command, or a cluster (`KUBECONFIG` points at an empty file). What clears a hit: [`precedents/finops.md`](../../../../snippets/precedents/finops.md).

## Report

One line per place, opening with its full `path:line` (something missing: the line that should have it): class, environment, the quantity with its unit (`<runs> × <replicas> × <calls>`, `GB per month, no end`), fix, proof. **No `$` here:** money is added only by `candidate-pricing`. Settled only in a provider's console: `Unconfirmed`, with that page named. Then **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)` or `blocked (<why>)`. A high row is refuted by someone who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)), or marked `self-verified`.
