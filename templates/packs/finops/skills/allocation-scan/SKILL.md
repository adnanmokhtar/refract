---
name: allocation-scan
description: "Use when asked which cloud resources have no owner, team or environment tag, or whether tags follow the policy. Finds keys missing in infrastructure code, wrong or drifting values, pods with no labels, and resources a runbook creates untagged."
kind: skill
pack: finops
allowed-tools: [Read, Grep, Glob, Bash]
---

# allocation-scan

Spend with no owner is spend nobody cuts. The policy says which keys and values count; this skill reads what the code really stamps, after defaults and modules.

## Run it

`bash <this skill's folder>/scripts/allocation-scan.sh <root>`. Each `== §…` line opens a group of places to read, not findings. Nothing under it: searched and empty. `NOT-RUN`: not searched. It needs the `unit-cost-probe` folder beside it (shared script). `RUN=<folder outside the repository>` keeps the tables, `DIRS="a b"` narrows the search.

**About 40 files or fewer, or no shell:** read every file whole, put each class to it, mark it `checked (manual)`. Find the policy first (`ai/finops/attribution.md`, a tag policy file, a lint rule). **No policy: every class is `blocked (no allocation policy)`**; never invent keys. Then one row per resource, pod template, namespace and create line.

## Classes

(`TG-n` = §n.) Low each; medium when a whole root or module has the gap: then one row, on the module or provider line.

**§1 A key is missing** (low). A resource that takes tags, and after defaults, module merges and its own tags still lacks one. AWS `default_tags` cover the types in that root except `aws_autoscaling_group`, which needs its own `tag` blocks with `propagate_at_launch`; each `provider` block and alias needs its own. DigitalOcean has no default: droplets, volumes, clusters, node pools and databases take `tags`; Spaces buckets and load balancers do not (read 2026-10-19). Safe: a type that cannot be tagged. → the provider default or the shared module. V575

**§2 A wrong value or a second spelling** (low). `production` where the policy lists `prod`; `Team` in one root and `team` in another. It is counted as untagged on the bill. Google Cloud keys are lower case only. No value list in the policy: `blocked`. Look in overlays and transformers too. → the policy's spelling, in one place. V575

**§3 Pods and namespaces with no label** (low; Hardening when one product owns the cluster). Cost tools read the **pod template** and the namespace; a label on the Deployment itself does not reach the pod. CronJobs keep theirs at `spec.jobTemplate.spec.template`. Safe: a `labels` transformer with `includeTemplates: true`, or the chart's `podLabels`. → that transformer. V576

**§4 Made by hand, untagged** (low). A create line in a runbook or script (`doctl`, `gcloud`, `az`, `hcloud`, `aws`) with no tag, label or project flag. Read the whole command, continued lines too. Ask which of tag or project the provider's invoice groups by. → the flag on every create line. V577

## Prove it

With the policy's keys: `REQ='["team","env"]' ALLOWED='{"env":["prod"]}' SCAN=<folder>` makes the script run `tags.jq` on each plan and `labels.jq` on each `render-<env>.json` (kustomize or Helm output as JSON). A missing key or wrong value prints; the fix makes the line go (V575, V576). Recipes: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § FinOps. Everything runs offline: never a billing API, a cloud command, or a cluster (`KUBECONFIG` points at an empty file). What clears a hit: [`precedents/finops.md`](../../../../snippets/precedents/finops.md).

To another command: how much of the bill this is, in money (`/audit-cost-attribution`, `bill-lane.py attribution`).

## Report

One line per place, opening with its full `path:line`: class, environment, the quantity with its unit (`<runs> × <replicas> × <calls>`, `GB per month, no end`), the fix, the proof. **No `$` here:** money is added only by `candidate-pricing`. Something missing opens on the line that should have it. Settled only in a provider's console: `Unconfirmed`, with that page named. Then one coverage line for **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)` or `blocked (<why>)`. A high row is refuted by someone who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)), or marked `self-verified`.
