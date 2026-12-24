---
name: iac-lifecycle-scan
description: "Use when asked whether an infrastructure change could delete or rebuild a database, bucket, volume or key, or to check count and for_each, moved and removed blocks, prevent_destroy, final snapshots or reclaim policy before an apply. Terraform, OpenTofu, CloudFormation, CDK, Pulumi, Kubernetes volumes."
kind: skill
pack: infrastructure
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: iac-lifecycle-scan

Most lost data is the engine doing what the files say. `validate` passes all of it, and scanners miss most.

A candidate is a finding when the root is **deployed** (a CI apply, a workspace, a runbook, or a module called from one: **the module default that reaches production decides**), the event happens (the next list edit, forced replacement, destroy or console click), the engine and provider **version** makes it true, and no other guard covers it.

## Run it

`bash scripts/iac-lifecycle-scan.sh <root>` from this skill's folder. The number that opens a group is the class. "Lacks" rows come from `scripts/blocks.awk`, which ignores comments; no row can also mean no such block.

Without Bash: read every root, module, stack and StorageClass. **List every resource that holds data, one line each, with every guard it has and every guard its type offers; an unset guard means the provider's default, usually off.** Then every `count`, `for_each`, `lifecycle`, `moved`, `removed` and provisioner.

## Classes

### 1. Counted by position
`count = length(var.x)`, a `for_each` key that changes, a CDK or Pulumi id built from a loop index, a logical id renamed with no alias. Removing the first item rebuilds every later one. Safe: `count = var.on ? 1 : 0`; a stable key with a `moved` block per address. High on data; medium else.

### 2. Lifecycle keys
`ignore_changes = all`, or a list that hides settings people still edit; `create_before_destroy` on a fixed unique name (the new one collides). Safe: ignoring what an autoscaler or deploy tool changes. Medium.

### 3. Forget instead of delete
`removed` or `lifecycle { destroy = false }` with no note of who owns the object now: it still runs and bills. On a store that can be force-replaced the plan is `forget, create`: a new **empty** one. Deleting a block whose only guard was `destroy = false`: Terraform deletes the object, OpenTofu forgets it. Needs Terraform 1.16 or Tofu 1.12. High on data.

### 4. A plan that rebuilds a store
`delete, create` on data. Only a plan shows it: a committed one, a CI artifact, or the plan lane. None: `blocked (no plan)`. Quote `replace_paths`, never a remembered attribute. Critical with no snapshot, restore and cut-over steps.

### 5. Steps the plan cannot show
A provisioner, `null_resource` or custom resource that migrates or changes data. Medium.

### 6. Never an empty plan
`timestamp()`, `uuid()` or `most_recent = true` feeding an argument; when that argument forces a rebuild it is §4 on each apply. Medium.

### 7. Nothing stops a delete
Ask **each** guard of **each** store:
- DEL-01 no final snapshot: `skip_final_snapshot = true`, ElastiCache with no `final_snapshot_identifier`
- DEL-02 no deletion protection (unset is off): RDS, Aurora, DynamoDB, load balancers, Hetzner; Cloud SQL needs both flags
- DEL-03 `force_destroy`, `force_delete`, `autoDeleteObjects`
- DEL-04 no engine guard: `prevent_destroy`, Pulumi `protect`, CDK `RemovalPolicy.RETAIN`, CloudFormation `DeletionPolicy` **and** `UpdateReplacePolicy`, StorageClass `reclaimPolicy: Retain`
- DEL-05 the key: `deletion_window_in_days` under 30 on the key that opens the data or its backups (`THR-KMS-WINDOW`); `delete_automated_backups` at its default

Safe: throwaway roots (TTL tag, per-PR name), unless the same module default reaches production; a cache with a rebuild path. High on a production system of record; low when a second guard exists.

## Plan lane (offline)

On a **copy**, never the repo, with fake provider keys and skip flags in an override file, all cloud variables unset:

```
SCAN="${SCAN:-$(mktemp -d "${TMPDIR:-/tmp}/iac.XXXXXX")}"
cp -R <the folder that holds the root and its local modules> "$SCAN/stack"; T="$SCAN/stack/<root>"     # delete the backend block in the copy
terraform -chdir="$T" init -backend=false && terraform -chdir="$T" plan -refresh=false -out=p && terraform -chdir="$T" show -json p > "$SCAN/plan.json"
jq -r -f scripts/plan-joins.jq "$SCAN/plan.json"        # from this skill's folder: class · address · detail
```

A data source that calls the cloud: `blocked (data source <address>)`. Rows `VIS` and `APIGW` belong to `serverless-reliability-scan`, `BUCKET-NO-VERSIONING` to `dr-audit` §7.

## Prove it

Shapes: [`terraform.md`](../../../../snippets/proof-oracles/terraform.md) V246 to V248, [`backups-and-deletion.md`](../../../../snippets/proof-oracles/backups-and-deletion.md) V249. Settled cases: [`precedents/infrastructure.md`](../../../../snippets/precedents/infrastructure.md) § 16 to § 29, § 52, § 59, § 62.

- §1: drop the first item in the copy and plan: later items show `delete, create`; after the fix only the dropped one is deleted.
- §6: two plans in a row, the second exits 2 with `-detailed-exitcode`.
- §7: `terraform test` with `mock_provider` asserting `== true` (unset reads null) fails first; `cfn-lint --include-checks I` prints `I3011`.
- **Never** apply, destroy, import, move or remove state, unlock, or plan against a real backend or account. `cdk diff` or `pulumi preview` that needs one is blocked.
- Never name a provider attribute from memory: read its docs at the locked version.
- A high finding is read again by `@infra-reviewer` ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, tag it `self-verified`.

Neighbours: backend, locks, pins `iac-state-scan`; the verdict on a pending plan `tf-plan-review`; backups that die with the store `dr-audit` §12; Kubernetes selectors `k8s-render-scan` §5; public access and IAM security `iac-scan`; the orphan's bill `iac-cost-scan`.

## Output

```
<file:line>  high  §7 DEL-01  <plan address>, <env>: <what one destroy or click takes>. Fix: <change>. Proof: <plan row | test | trace | unconfirmed: step>
§1 1 found · §4 blocked (no plan) · … · not run: <why>
```

Keep the plan address (`module.db.aws_db_instance.main`): `tf-plan-review` joins on it. All seven classes get a state.
