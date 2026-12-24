# Proof oracles: FinOps, budgets and cost tags

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

A missing guardrail is proved from files; money spent only from the user's billing export. **Assert a quantity, a shape or a sum, never a price from memory**: a `$` appears only in V589. Family **P** is a plan or render, **L** a lint, **S** a stub or fake timer, **E** an emulator or scratch read-back, **R** a reconciliation, **T** a documented console-only control. A **T** proof alone is Hardening or Unconfirmed, never a Finding.

- No cloud credentials: unset the `AWS_*`, `GOOGLE_*`, `AZURE_*` and `DIGITALOCEAN_*` variables; `KUBECONFIG` points at an empty scratch file; Terraform plans with fake credentials and `-refresh=false`.
- Limits, caps, schedules and tag keys are read from the files the system reads.
- Containers start with `--rm`, a name the run owns and a port on 127.0.0.1; the report says they were removed.

Settled questions: [`../precedents/finops.md`](../precedents/finops.md).

## Harnesses

- **The plan** (V570, V571, V575, V583, V584, V582's IaC half): reuse the offline `plan.json` that
  infrastructure `iac-cost-scan` left under `$SCAN` when that pack ran; otherwise `terraform init
  -backend=false`, fake credentials, `terraform plan -refresh=false -out="$OUT/p"`, `terraform show -json`.
  `guardrail-scan`'s `guard.jq` and `allocation-scan`'s `tags.jq` are the assertions: the fix's re-check is
  the same `jq` on the patched plan, and the row disappears. A repo with Terraform 1.6+ keeps the proof as
  a `.tftest.hcl` with `command = plan` and `assert` blocks over the same values.
- **The render** (V573, V576, V586, V588): `k8s-render-scan` § 0's `render-<env>.json` when the
  infrastructure pack ran; else `kustomize build` / `helm template` per env with `KUBECONFIG` empty,
  converted to JSON and walked with `labels.jq` or a Conftest/Kyverno policy kept in the repo.
- **Lints** (V572, V574, V577, V589): the owning detector's own grep, narrowed to the class, is the
  failing-first test; it is committed as a CI step (`rg` over the workflow, runbook or Markdown paths,
  exit non-zero on a hit) so the guardrail cannot silently return.

## Class variants

### V570. Budget plan assertion (`guardrail-scan` §1–§3)

- every billing scope (each account, project, subscription root and each runbook-created account); a budget created by a module (walk `module_calls`); both rule types (FORECASTED below 100 %, ACTUAL at 100 %); every notification's recipient: an e-mail list, a topic with an `aws_sns_topic_subscription`, a GCP channel, `disable_default_iam_recipients = true` with no channel; a shared no-reply alias
- pass: every scope bounded and heard; an org-level budget cited by account id (`precedents/finops.md` § 9) and a DigitalOcean runbook line with its read-back (§ 10, Hardening "console-only") are the controls

### V571. Anomaly plan assertion (`guardrail-scan` §4)

- **Proof**: an `aws_ce_anomaly_monitor` of type DIMENSIONAL over SERVICE (or a CUSTOM monitor per cost category) and an `aws_ce_anomaly_subscription` whose `threshold_expression` is relative (`ANOMALY_TOTAL_IMPACT_PERCENTAGE`) or sized below the smallest service's spend; `N/A (no anomaly API)` on a provider without one
- no monitor; one monitor over the account total; a DIMENSIONAL monitor over another dimension; a subscription with an absolute threshold above every service's spend; a subscription with no subscriber
- pass: a per-service (or per-category) monitor with a relative threshold and a live subscriber; a provider with no anomaly API prints `N/A`, never a pass

### V572. Estimate-step lint (`guardrail-scan` §5)

- **Proof**: every workflow job that runs `terraform`/`tofu`/`pulumi`/`cdk` plan or apply on a path has an estimate step on the same paths and trigger; where the user already holds a key, a throwaway change adding a priced resource shows a non-zero delta (list price, labelled); without a key, documentary (`T`)
- a workflow applying IaC with no estimate step; an estimate step on other paths or triggers than the apply; a step marked `continue-on-error` that nobody reads; a monorepo with several IaC roots and one step
- pass: the step runs on every applied root and trigger; a DigitalOcean, Helm or Pulumi repo prints `N/A (no supported estimator)` (§ 26)

### V573. Non-prod policy test (`guardrail-scan` §6)

- a staging or preview namespace with no `ResourceQuota` or `LimitRange`; a preview root with no TTL tag and no destroy job; a non-prod node pool, Cloud Run service or ScaledObject with min > 0 and no off-hours schedule; an over-quota pod; a TTL-less preview manifest
- pass: rejected by the policy test; a prod floor bought for availability (§ 5) and a local `kind` or compose env (§ 12) are the controls

### V574. Suppression expiry (`guardrail-scan` §7)

- `amtool silence add --duration=8760h` (or an `--end` months out, or a silence re-added on a schedule: the CLI default is 1h); a silence object whose `endsAt` is past the team's maximum window; a cost or budget alert rule commented out; a snooze with no end; an anomaly subscription threshold no service can reach
- pass: every suppression ends within the team's maximum window; an inhibit rule that encodes topology on equal labels is the control (§ 11)

### V575. Tag walk (`allocation-scan` §1, §2)

- a resource with per-resource tags only; a provider with no `default_tags`; a module-created resource; a key spelled `Team` and `team`; a value `production` where the policy allows `prod`; a GCP resource with `labels` missing a key
- pass: every taggable resource carries the keys and allowed values; untaggable types (§ 14) are counted as such, never as untagged

### V576. Label walk (`allocation-scan` §3)

- labels on the Deployment's metadata but not its pod template; a CronJob whose job template lacks them; a namespace with only Pod Security labels; one env overlay that drops a label transformer; a kustomize `labels` transformer without `includeTemplates: true`
- pass: every pod template and namespace in every env carries the keys; a single-product cluster is Hardening until a second owner shares it (§ 13)

### V577. Runbook create lint (`allocation-scan` §4)

- **Proof**: every `doctl … create`, `gcloud … create`, `az … create`, `hcloud … create`, `aws … create-*` line in runbooks and scripts (continuations joined) carries `--tag-names` / `--tags` / `--labels` / `--project-id`
- a single-line create; a create split over `\` continuations; a create inside a shell script; a create in a Markdown table row (prose, dropped); a `--project-id` without `--tag-names` where the policy needs the tag
- pass: every create line carries the flag the policy names; which axis the DigitalOcean invoice groups by (tag or project) is read from the policy, never assumed
