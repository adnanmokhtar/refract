---
name: iac-state-scan
description: "Use when asked whether two applies can collide, whether an install gives the same version tomorrow, or to check the Terraform backend, state lock, secrets in state, provider, module and Helm chart versions, drift or shared environments. Terraform, OpenTofu, Terragrunt, Pulumi, Helm, Argo CD, Flux."
kind: skill
pack: infrastructure
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: iac-state-scan

The state file and the versions an apply resolves decide what the next apply does, and nobody reviews them. The worst pins are often in runbooks: a `helm upgrade --install` with no `--version` installs whatever is newest that day.

A candidate is a finding when there is **more than one writer or a production path** (CI, a workspace, a runbook the team follows), the race or drift happens, the engine **version** makes it true, and nothing already covers it.

## Run it

`bash scripts/iac-state-scan.sh <root>` from this skill's folder. With Kubernetes, run `k8s-render-scan` first and pass `SCAN=<its folder>`: its `inventory-platform.tsv` lists every install line. The number that opens a group is the class.

Without Bash: read every `terraform {}`, `backend`, `provider`, `module`, `variable` and `output` block, lock file, CI apply job, runbook, script, Argo and Flux file. **Ask §3 of every install line in every runbook and script, not of the first.**

## Classes

### 1. Backend and lock
A shared root with no backend, state in git, `file://` for Pulumi, or an S3 backend with no lock; `dynamodb_table` alone (deprecated, and `use_lockfile` is off by default); no `encrypt`; the state bucket without versioning. Safe: `cloud {}`; `use_lockfile = true` on Terraform or Tofu 1.10 and later; one person's own local state. High.

### 2. Secrets that print
A secret-shaped `variable` or `output` with no `sensitive = true`: it appears in plan output and CI logs. Better: `manage_master_user_password`, write-only `*_wo`, an ephemeral resource. The value itself in state is security's: without that pack list it as `security-class (owner pack not installed)`. Medium.

### 3. Versions that move
- TF-03 no `required_version`, a provider with no constraint, no lock file, or a lock without the CI platform's hashes
- TF-04 a module at `?ref=main` or a registry module with no `version`
- PIN-HELM `helm upgrade --install` with no `--version` in a runbook, script or CI; `helm_release` with no `version`; Argo `targetRevision: HEAD` or a branch; a Flux range

A version passed through a variable or array is a pin until you read the variable. A child module's `>=` is meant. A tag instead of a SHA is Hardening unless the repo's policy wants SHAs. Local-stack runbooks are Hardening. One cause in many lines is one finding that **lists every line**. Medium.

### 4. Applied without being read
CI runs `apply -auto-approve` on a fresh plan rather than the saved one; `-target` in the normal pipeline; no scheduled `plan -refresh-only -detailed-exitcode`, so nobody hears of drift. Medium; low for `-target`.

### 5. Environments that share
One root switched by `terraform.workspace`, one backend key, or one credential for production and the rest. Feature workspaces on one non-production account are fine. Medium.

### 6. Tags and checks
TF-15 no `default_tags` on a deployed root, so orphans have no owner; TF-16 no test or `check` for a production rule. Low. With finops installed, required keys are `allocation-scan` §1.

## Prove it

Shapes: [`terraform.md`](../../../../snippets/proof-oracles/terraform.md) V244 (lock, state), V245 (pins). Settled cases: [`precedents/infrastructure.md`](../../../../snippets/precedents/infrastructure.md) § 7, § 18, § 27, § 45, § 55 to § 58, § 63.

- §1: on a copy, two `plan -lock-timeout=0s` at once: one must fail on the lock.
- §2: `plan` or `terraform test` fails with "Output refers to sensitive values"; `validate` alone passes many of these.
- §3: `init -backend=false -lockfile=readonly` fails first, passes after. A chart: `helm search repo <chart> --versions` with scratch Helm homes and an empty `KUBECONFIG`.
- `tflint` is the scanner that sees most pins; scanner silence proves nothing.
- **Never** touch the real state: no `init` on a configured backend, no unlock, pull, push, move, remove or import. Cloud variables unset. Bucket versioning is a live read on a profile the user confirmed, else `NO-DATA(state bucket)`. Never `helm install`, `upgrade` or `list`.
- A high finding is read again by `@infra-reviewer` ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, tag it `self-verified`.

Neighbours: rebuilds and deletion guards `iac-lifecycle-scan`; a retired controller or removed chart version `k8s-api-version-scan` §4; a one-replica component `k8s-availability-scan` §9; live GitOps drift devops `gitops-audit`; CI permissions security `ci-security-scan`; movable image tags security `iac-scan`.

## Output

```
<file:line>  medium  §3 PIN-HELM  <release, env>: <what moves, when, what breaks>. Fix: <version or block>. Proof: <run | trace | unconfirmed: step>
   also: <file:line>, <file:line>
§1 1 found · §2 none · … · not run: <why>
```

No engine in the repo: §1, §2, §4 to §6 read `N/A (no IaC engine)`; §3 still runs on the runbooks. All six classes get a state.
