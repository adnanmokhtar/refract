# Proof oracles: infrastructure, Terraform

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Tier **T** is a tool on files, **P** the offline plan JSON, **K** a scratch kind cluster, **H** the edge harness, **L** live and read-only, **S** a static trace with both ends, defaults included.

- Copies under `$SCAN`, offline plans and scratch clusters only. No `apply`, `destroy`, `import`, `state mv/rm`, install or patch anywhere else, ever.
- Every `kubectl`, `helm` and `kind` call carries `KUBECONFIG="$SCAN/kind.kubeconfig"`; an unset one is refused, and `~/.kube/config` is never read.
- Terraform: `init -backend=false` on a copy, fake credentials, `plan -refresh=false`, `mock_provider`. Never run `gixy --fix`, `helm dependency update` or `checkov --download-external-modules` in the project tree.
- Read the versions first (Terraform, Kubernetes minor, Helm major, controller tag). Version not read: Unconfirmed, with the probe written out.
- Count objects, not exit codes: a tool that read fewer objects than were rendered is NOT-RUN for the rest. A live target the user did not confirm is `NO-DATA(<target>)`.

Settled questions: [`../precedents/infrastructure.md`](../precedents/infrastructure.md).

## Offline Terraform (`terraform test` + plan JSON)

```hcl
# tests/ops_invariants.tftest.hcl, beside a COPY of the module under test
mock_provider "aws" {}
run "data_stores_survive_destroy" {
  command = plan
  assert {
    condition     = aws_db_instance.orders.deletion_protection == true
    error_message = "deletion_protection not true (unset reads null)"
  }
  assert {
    condition     = aws_db_instance.orders.skip_final_snapshot == false
    error_message = "skip_final_snapshot"
  }
}
```

```bash
terraform -chdir="$SCAN/mod" init -backend=false && terraform -chdir="$SCAN/mod" test -json
terraform -chdir="$SCAN/stack" plan -refresh=false -out=tfplan && terraform -chdir="$SCAN/stack" show -json tfplan > "$SCAN/plan.json"
jq -r '.resource_changes[]|select(.change.actions|index("delete"))|"\(.address) \(.change.actions|join(",")) \(.change.replace_paths//[])"' "$SCAN/plan.json"
```

The plan needs fake credentials with the provider's skip flags (`skip_credentials_validation`,
`skip_requesting_account_id`, `skip_metadata_api_check`) and no data source that calls an API.
Tofu needs valid-looking ARNs in `mock_resource` defaults. A root output that references a sensitive
attribute aborts the test run first: test a child module, or that output is the TF-11 finding.
Module-nested resources live under `.configuration.root_module.module_calls.<m>.module.resources`;
walk them recursively. `plan-joins.jq` (`iac-lifecycle-scan/scripts/`) holds the stateful-replace,
queue-visibility (`VIS`), API-Gateway ↔ Lambda and bucket ↔ versioning joins.

## Class variants

### V244. State lock, hygiene and plan discipline: parallel plan + test (`iac-state-scan` §1, §2, §4–§6)

- backend `s3` with `dynamodb_table` only (deprecated), no `use_lockfile = true`, no `encrypt`; local state or no backend in a team repo (CODEOWNERS, a CI apply job); a committed `*.tfstate*`; Terragrunt `remote_state {}`; Pulumi `backend.url` / `PULUMI_BACKEND_URL`; Tofu `encryption {}` absent where policy needs it
- TF-11: a secret-shaped `variable` without `sensitive = true`, outputs referencing it, `random_password` / `tls_private_key` outputs; a write-only `*_wo` argument or ephemeral resource available at the locked provider version and unused (TF-02 values → security `secret-scan-method`)
- TF-09 no scheduled `plan -refresh-only -detailed-exitcode`; TF-14 `-target=` / `-exclude=` outside a break-glass runbook; an apply of a fresh plan instead of the saved file; CFN `detect-stack-drift` never run
- TF-12 `terraform.workspace ==` branching on prod; one backend key for every environment; prod and non-prod sharing credentials; TF-15 `default_tags` absent (plan `tags_all == {}`); TF-16 no `*.tftest.hcl`, `precondition` or `check` (low)
- pass: one of two parallel `plan -lock-timeout=0s` fails on the lock; the state bucket is versioned; `terraform test` is clean of "Output refers to sensitive values"; a scheduled drift job exits 0 or 2, never unread

### V245. Pinning (IV-3): readonly init (`iac-state-scan` §3)

- `required_version` absent or open-ended; each `required_providers` entry without a constraint; `.terraform.lock.hcl` missing or missing a CI platform (`runs-on`); a git module without a SHA (a tag pin is precedents § 27); a registry module without `version`; nested module sources inside fetched modules; TF 1.15 dynamic sources resolved; Terragrunt `source = "…?ref="`; Pulumi and CDK package lockfiles
- PIN-HELM: `helm (upgrade --install|install) <rel> <repo>/<chart>` without `--version` in a runbook, Makefile or CI file; Argo `targetRevision: HEAD`, `*` or a range; Flux `HelmRelease.spec.chart.spec.version` with a semver range
- pass: `init -lockfile=readonly` succeeds on every CI platform, `modules.json` resolves to immutable refs, and every platform-component install names a `--version`

### V246. Identity (IV-4): churn plan (`iac-lifecycle-scan` §1)

- **Proof**: Churn plan: removing item 0 of a `count` collection plans delete/create on every later index before the fix, only the intended key after
- `count = length(<collection>)` → `for_each` keyed by a stable id + a `moved` block per address, module renames included; a `for_each` key derived from a mutable value
- CDK construct-id churn in loops (`` new X(this, `…${i}`) ``), `overrideLogicalId`, `cdk refactor`; Pulumi rename or re-parent without `aliases`; CFN logical-id rename base → head
- Kubernetes selectors changed through a label helper or `commonLabels` (V265 owns the apply proof)
- pass: the churn plan after the fix destroys only the intended key; `cdk diff` / `pulumi preview` show no replace of a stateful resource

### V247. Lifecycle and refactor blocks: two plans (`iac-lifecycle-scan` §2, §3, §5, §6)

- TF-06 `ignore_changes = all` (autoscaler-mutated fields are precedents § 25); `create_before_destroy` on a fixed-name resource
- TF-07 `removed {}` or `lifecycle { destroy = false }` (TF 1.16 / Tofu 1.12) or Tofu `enabled =` where destroy was meant: an orphan that keeps billing (precedents § 28)
- TF-10 `provisioner "local-exec"`, `null_resource` / `terraform_data` migrations, `data "external"`
- TF-13 perpetual diff: `timestamp()`, `uuid()`, `most_recent = true` feeding an `ami`
- pass: a second consecutive plan is empty; `action_reason` and Tofu's forgotten count match the documented hand-off (ADR); no side effect lives only in a provisioner

### V248. Stateful replace: plan + conftest (`iac-lifecycle-scan` §4)

- `.change.actions == ["delete","create"]` or `["create","delete"]` on a stateful type (DB instance or cluster, volume, bucket, file system, KMS key, queue with messages, DNS zone, StatefulSet PVC) with its `replace_paths`; a ForceNew attribute edited (engine, AZ, `storage_encrypted`, `identifier`, Azure geo-redundant backup)
- CFN replacement in a change set; `cdk diff` `[-/+]`; Pulumi `replace`
- pass: the conftest deny over the plan fails before the fix; after it the plan shows an in-place update, or the replacement carries a snapshot → restore → cut-over plan with an ADR (`/infra-fix` stops before it)
