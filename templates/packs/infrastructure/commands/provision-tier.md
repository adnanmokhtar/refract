---
description: Provision a new environment tier (dev / staging / prod / DR). IaC-driven; produces resources at right size + IAM scoped + observability wired + cost-tagged from day 1.
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
disable-model-invocation: true
---

# /provision-tier

A new environment tier is high-leverage but easy to ship wrong: over-provisioned, IAM too broad, no observability, untagged for cost. This command produces a tier that's correct from day 1.

## The Premise (read this first, internalize, do not deviate)

**Existing tiers are the truth. New tier mirrors closest sibling tier (dev/staging/prod) with explicit per-resource overrides only.** If `infra/terraform/tiers/staging/` exists, it IS the convention for any new staging-class tier — module set, module call order, tag schema, naming pattern, IAM scoping idiom, observability wiring, alert routing. Do NOT compose a fresh tier from cloud-vendor reference architectures; do NOT copy prod into a new dev tier; do NOT mix idioms across siblings.

**The closure verb is `mirror-sibling-tier-with-overrides`.** Before generating, the agent MUST:
1. List `infra/terraform/tiers/*/` (or pulumi/cdk equivalent) and pick the closest sibling by tier purpose (new prod region → existing prod; new dev → existing dev; new staging → existing staging; new DR → existing prod with HA).
2. Read the sibling's `main.tf` (or root) end-to-end and record: module set called, module argument shape, tag schema (keys + value source), CIDR allocation pattern, instance-class progression by tier, multi-AZ flags by tier, backup retention by tier, IAM `ci_role` shape, observability `send_to` target, alert routing target.
3. Generate the new tier with the SAME module set and SAME argument shape; per-resource overrides MUST be explicit (`instance_class = "db.t4g.small"  # diverges from staging: tier is dev, smaller`) — silent value changes are forbidden.

**Mechanical halt — sibling-resource-shape parity (mandatory before `terraform plan`):**
1. Untagged-resources halt: any module call missing `tags = local.tags` → halt. Any resource block creating an AWS/GCP/Azure resource without tags propagation → halt.
2. Missing-labels halt: `local.tags` MUST contain every key the sibling tier sets (`Environment`, `ManagedBy`, `CostCenter`, `Owner`, plus any sibling-specific) → halt on any missing key.
3. Missing-module halt: every module the sibling tier calls MUST appear in the new tier OR carry an explicit `# omitted: <reason>` comment. Silent omission of `observability` / `alerts` / `secrets` / `iam` → halt.
4. Missing-probes-equivalent halt: every stateful resource (RDS, ElastiCache, etc.) MUST have a backup config + at least one alert wired (the infra equivalent of liveness/readiness). Missing → halt.
5. Missing-limits halt: every compute module call MUST set `min_size` AND `max_size` (or vendor equivalent); unbounded → halt.
6. IAM-scope halt: any `allowed_actions` containing `*:*` outside an explicit `break-glass` role → halt.
7. Secret-inline halt: any literal credential / API key in `.tf` files → halt; force `secrets-manager` module path.
8. OIDC halt: any CI integration creating long-lived `aws_iam_access_key` resources → halt.
9. **State-isolation halt**: no `backend` block, a backend `key` shared with another tier, or a backend with no locking → halt. A tier whose state can be clobbered by a concurrent apply is not provisioned, it is a race.
10. **Version-constraint halt**: no `required_version` / `required_providers` constraint, or a missing/uncommitted `.terraform.lock.hcl` → halt. Without them the plan reviewed and the plan applied can resolve different provider versions — the IaC analogue of an unpinned image tag, which this pack forbids everywhere else.
11. **Cost-ceiling halt**: the tier's worst-case monthly spend must be computable BEFORE apply — every autoscaling module's `max_size` × instance price, plus the fixed per-tier charges (NAT, LB, control plane, managed DB). If it cannot be stated, the tier is unbounded cost → halt. `/k8s-generate` already halts on this for one service; a whole cloud tier gets no weaker a gate.

If no sibling tier exists, this tier is the new gold standard: under the project's `askPolicy` `technical: ask`, halt and ask the user to point at a gold-standard tier or confirm that; under `technical: decide`, take it as the new gold standard and list that in the end report. Either way the IaC is reviewed by `infra-architect` + `tf-plan-review`, and the apply itself is asked under any policy ([`ask-policy.md`](../../../snippets/ask-policy.md) § 6).

**The agent does NOT:**
- Compose a tier from scratch when a sibling exists in the same repo.
- Copy prod values into a non-prod tier silently — every value crossing tier boundary is an explicit override with a comment.
- Skip a module the sibling has — observability and alerts and backups are not optional.

## Phases applied

All 7.

## When to use

- New environment (staging / prod / DR).
- New region.
- Per-customer dedicated tenant (large enterprise SaaS contract).
- Disaster recovery setup.

## Phase 1 — Understand

- Tier purpose: dev / staging / prod / DR / per-customer / per-region.
- Cloud + region(s).
- Expected scale: requests/sec, data volume, peak users.
- Compliance: PCI / HIPAA / FedRAMP / GDPR boundaries.
- Multi-tenancy: isolated per customer or shared?
- Existing IaC pattern (Terraform / Pulumi / CloudFormation / CDK).

## Phase 2 — Organize

A tier provision touches:
1. **Network** — VPC, subnets, NAT, peering, transit.
2. **Compute** — EC2 / EKS / ECS / Lambda capacity.
3. **Data** — RDS, ElastiCache, S3 buckets, queues.
4. **IAM** — roles, policies, OIDC for CI.
5. **Secrets** — Secrets Manager / KMS / Vault.
6. **Observability** — CloudWatch / Datadog connection, log routing, metrics scrape, alerts wired.
7. **DNS + TLS** — Route53 / ACM certs / health checks.
8. **CDN + WAF** — CloudFront / WAF rules.
9. **Backup + DR** — automated backups, RPO/RTO targets, restore drill.
10. **Cost** — budgets, anomaly alerts, tags from day 1.

## Phase 3 — Retrieve

- Existing IaC modules: `infra/terraform/modules/<name>/`.
- `ai/architecture.md` — current topology + module boundaries.
- Compliance constraints in `ai/decisions/`.
- Vendor-specific guidance: AWS Well-Architected, GCP best practices.

## Writer — platform-engineer (one writer of CI / IaC)

Phase 4 is written by **`@platform-engineer`** (`.claude/agents/platform-engineer.md`, devops pack), when the devops pack is installed, dispatched once with a
[delegation brief](../../../snippets/delegation-brief.md): `task` = the IaC root Phase 2 planned and
why, the Phase 3 facts (stack, sibling conventions, the paths it may touch), and the Phase 4 rules
below by heading — it reads this file, you do not paraphrase it. It returns `DONE <paths> + the
plan/diff/dry-run output`; you run Phase 5–6 on what it wrote, and a Phase 6 finding goes back to it
as a new task — you never patch the emitted file beside it. Inside a run (`/add-feature` P6 infra
task) it is the only writer of those paths: `ownership-guard.py` denies them to any other agent
while the run is open. **Without it** (devops pack not installed, or minimal mode with no
`.claude/agents/platform-engineer.md`): print `HANDOFF UNROUTED (devops not installed) —
@platform-engineer; Phase 4 written by the main session` and run Phase 4 yourself, as before.

## Phase 4 — Generate (the IaC)

For Terraform (illustrative):

```hcl
# tiers/staging/versions.tf — halt #10
terraform {
  required_version = "~> 1.16"                 # read the repo's own constraint; do not copy this. Current on 2026-10-10:
                                               # Terraform 1.16.5 (releases.hashicorp.com), OpenTofu 1.13.1 (github.com/opentofu/opentofu/releases)
  required_providers {
    aws = { source = "hashicorp/aws", version = "~> 6.0" }   # confirm on the provider's release page
  }
}
# .terraform.lock.hcl is committed alongside it.

# tiers/staging/backend.tf — halt #9: state isolated PER TIER, and locked
terraform {
  backend "s3" {
    bucket       = "<tf-state-bucket>"
    key          = "staging/terraform.tfstate"   # never shared with another tier
    region       = "<region>"
    encrypt      = true
    use_lockfile = true    # S3-native locking. HashiCorp's backend docs: "DynamoDB-based locking
                           # is deprecated and will be removed in a future minor version"
                           # https://developer.hashicorp.com/terraform/language/backend/s3
  }
}

# tiers/staging/main.tf

module "network" {
  source = "../../modules/network"
  cidr_block = "10.10.0.0/16"
  azs = ["us-east-1a", "us-east-1b", "us-east-1c"]
  tags = local.tags
}

module "kubernetes" {
  source = "../../modules/eks"
  cluster_name = "staging"
  vpc_id = module.network.vpc_id
  subnet_ids = module.network.private_subnet_ids
  node_groups = {
    default = {
      desired_size = 3
      min_size = 2
      max_size = 10
      instance_types = ["m6i.large"]   # right-sized for staging; not over-provisioned
    }
  }
  tags = local.tags
}

module "rds" {
  source = "../../modules/rds"
  identifier = "staging-app"
  instance_class = "db.t4g.medium"  # smaller than prod's m6i.large
  multi_az = false                   # staging doesn't need HA; saves cost
  backup_retention_days = 7
  tags = local.tags
}

module "secrets" {
  source = "../../modules/secrets-manager"
  secrets = ["db-password", "api-keys/stripe", "api-keys/sendgrid"]
  rotation_lambda_arn = module.rotation.lambda_arn
  tags = local.tags
}

module "iam" {
  source = "../../modules/iam"
  oidc_provider = "https://token.actions.githubusercontent.com"
  ci_role = {
    name = "ci-staging-deployer"
    allowed_actions = ["eks:DescribeCluster", "ecr:GetAuthorizationToken", "s3:GetObject"]
    allowed_resources = ["arn:aws:eks:us-east-1:${data.aws_caller_identity.current.account_id}:cluster/staging"]
  }
  tags = local.tags
}

module "observability" {
  source = "../../modules/observability"
  cluster_name = "staging"
  send_to = "datadog"  # or "cloudwatch", "prometheus"
  tags = local.tags
}

module "alerts" {
  source = "../../modules/alerts"
  pagerduty_integration = "staging-low-priority"  # tickets, not pages
  slo_burn_rate_targets = local.slo_targets_staging
  tags = local.tags
}

locals {
  tags = {
    Environment = "staging"
    ManagedBy   = "terraform"
    CostCenter  = "engineering"
    Owner       = "platform-team"
  }
}
```

Manifest checklist (every tier MUST have):

- [ ] VPC with private + public subnets.
- [ ] NAT for private-subnet egress (cost-aware: NAT instance for dev; NAT Gateway HA for prod).
- [ ] IAM scoped to least-privilege (no `*:*` outside emergency break-glass).
- [ ] Secrets in Secrets Manager / Vault, not env vars in IaC.
- [ ] OIDC federation for CI; no long-lived access keys.
- [ ] Logs shipping to centralized backend.
- [ ] Metrics shipping to centralized backend.
- [ ] At least one heartbeat alert per service.
- [ ] Cost tags on EVERY resource (Environment, ManagedBy, CostCenter, Owner).
- [ ] Backup automation for stateful resources.
- [ ] DNS + TLS automated (no manual cert renewals).
- [ ] WAF + CDN for public ingress.
- [ ] Budgets + anomaly detection.

## Phase 5 — Update

- `ai/architecture.md` — note new tier in topology.
- `ai/runbooks/tier-<name>.md` — runbook: how to deploy, common ops, escalation.
- `ai/decisions/<NNNN>-tier-<name>.md` — ADR if non-default config.
- `infra/terraform/tiers/<name>/` — IaC files.
- CI/CD pipelines — tier deploy job added.
- Observability dashboards — tier-scoped variants created.

## Phase 6 — Validate

Validation splits into two classes. The agent runs the first class itself; the second class is a **live** checklist a human operator runs against the applied tier — the agent cannot verify these without executing `apply` and live traffic, so it MUST NOT report them as auto-passed.

### 6a — Static gates (agent-run, before apply)

These are checkable from the plan + IaC source, so the agent does them and gates the apply:

- **The pack's detectors on this command's own output**, offline (no backend, no credentials, `KUBECONFIG` an empty scratch file):
  - `iac-state-scan` on `tiers/<name>/`: backend per tier with `use_lockfile`, no committed state, pinning (`required_version`, providers, lock file, module refs), one backend key per tier (§ 1, § 3, § 5). 0 rows, or each row fixed.
  - `iac-lifecycle-scan` on `tiers/<name>/` and the modules it calls: `count` over collections, `ignore_changes`, refactor blocks, and § 7 deletion safety on every stateful resource (`deletion_protection == true`, final snapshot, no `force_destroy`, KMS window ≥ `THR-KMS-WINDOW`), plus its plan lane: `init -backend=false` and `plan -refresh=false` on a copy with fake credentials, `plan-joins.jq` rows.
  - `dr-audit` on the stateful stores the tier adds (backups, PITR, retention ≥ `THR-BACKUP-RETENTION`, a destination outside the app's own bucket) and `iac-cost-scan` for the quantity arithmetic of every always-on and autoscaled resource.
- **The real plan is the user's step** (their backend and credentials, or the CI plan job): `terraform plan -out=tfplan -detailed-exitcode && terraform show -json tfplan > tfplan.json`. The agent never runs it on an ambient profile; it runs it only on a backend, workspace and profile the user confirms in this session.
- Dispatch the `tf-plan-review` skill on that saved `tfplan.json` — the verdict over `iac-lifecycle-scan`'s rows joined by plan address (replacements, forgets, deletes, weak deletion guards), with exposure and IAM widening cited from security `iac-scan` § 4 when installed. **A BLOCK verdict halts before apply.**
- Cost-tag static audit: every resource block in the generated `.tf` carries `tags = local.tags` and `local.tags` has the full sibling key set (re-run of the mechanical halt).
- IAM static scope: no `*:*` outside an explicit break-glass role; OIDC federation present, no long-lived `aws_iam_access_key`.
- `min_size`/`max_size` set on every compute module; backup config present on every stateful resource.
- **Worst-case monthly spend computed and printed** (halt #11): `iac-cost-scan` writes the quantities (every `max_size` × its unit, plus fixed per-tier charges: NAT, load balancers, control plane, managed DB); each unit is priced from a dated pricing page or a bill line (finops prices it when that pack is installed), never a remembered rate. State the assumptions. A tier nobody can price is a tier nobody can approve.
- State backend present, `key` unique to this tier, locking enabled, and no deprecated `dynamodb_table` (halt #9).
- `required_version` / `required_providers` constrained and `.terraform.lock.hcl` committed (halt #10).
- Budget + anomaly alarm resources declared in the plan, with the budget threshold set relative to the computed worst case rather than to a round number.

### 6b — OPERATOR CHECKLIST (live — human runs post-apply, NOT auto-passed)

The agent prints this as an unchecked checklist for the operator to work through after `terraform apply`. These require a real apply + live traffic + a deliberate fault, none of which the agent performs:

- [ ] `terraform apply` succeeded (operator ran it; no partial-apply / tainted resources).
- [ ] Smoke deploy a hello-world service → reaches the tier through the full stack (DNS → CDN → ALB → EKS → app → DB).
- [ ] Logs visible in centralized backend (confirm a real log line landed).
- [ ] Metrics visible in centralized backend (confirm a real series appeared).
- [ ] One alert deliberately fired → verify it triggers AND routes to the right channel/rotation.
- [ ] IAM Access Analyzer + IAM Access Advisor run against the live account → clean.
- [ ] Cost-tag audit against live resources (cloud-side, not just IaC) → 100% tagged.
- [ ] Budget + anomaly alarms confirmed active in the console.

Until the operator confirms 6b, the tier is **PROVISIONED, NOT VALIDATED** — the agent reports it as such.

## Phase 7 — Improve

- Reusable patterns extracted as new modules.
- Tier-divergent design choices ADR'd.
- Runbook tested by a NON-author (do they understand it?).

## Output format

```
## /provision-tier complete

Tier: <name>
Cloud + region: <provider> / <region>
Resources: <count> across <module-count> modules
IaC: <terraform/cf/pulumi> in <path>
Compliance: <if applicable>

Status: PROVISIONED, NOT VALIDATED (live gates pending operator)

Static gates (agent-verified, pre-apply):
- iac-state-scan / iac-lifecycle-scan / dr-audit / iac-cost-scan on tiers/<name>/: <0 rows | rows fixed>
- offline plan (copy, -backend=false, -refresh=false): <n> creates · plan-joins.jq rows: <n>
- tf-plan-review (on the user's saved plan): <APPROVE | BLOCK — blockers listed>
- state backend: per-tier key, locking on (no deprecated dynamodb_table)
- version pinning: required_version + required_providers set; .terraform.lock.hcl committed
- cost-tag static audit: 100% of IaC resources tagged
- IAM static scope: no `*:*` outside break-glass; OIDC only
- limits + backups: set on all compute / stateful modules
- worst-case monthly spend: $<N> (<assumptions>)
- budget + anomaly resources: declared in plan, threshold set against the computed worst case

Operator checklist (live — NOT auto-passed, run after apply):
- [ ] terraform apply succeeded
- [ ] smoke deploy reaches app through full stack
- [ ] logs + metrics visible in backend
- [ ] deliberate alert fired + routed correctly
- [ ] IAM Access Analyzer/Advisor clean (live)
- [ ] cost-tag audit clean (live, cloud-side)
- [ ] budget + anomaly alarms active in console

Files written:
- infra/terraform/tiers/<name>/
- ai/runbooks/tier-<name>.md
- ai/architecture.md (updated)
```

## Hard rules

- **Tagged at creation, never retro-tagged.** Tagging is required at apply, not after.
- **Secrets in a manager, never in IaC.** Even encrypted-state — secrets manager is the source of truth.
- **OIDC for CI; never long-lived IAM keys.**
- **Right-sized for the tier, not copy-pasted from prod.** Dev / staging instances are smaller.
- **Observability + at-least-one alert wired before traffic.** Operating blind = inviting an outage.
- **Backups configured for stateful resources before traffic.**
- **State isolated per tier and locked.** One shared state file is one shared blast radius.
- **Provider versions constrained and locked.** The plan you reviewed must be the plan that applies.

## Failure modes

- Copy-pasted prod IaC for staging → 10× over-provisioned.
- Permissions copy-pasted → too broad for the tier.
- Forgot one tag → cost-attribution gap.
- TLS cert expires in N days; no auto-renewal → outage.
- VPC CIDR overlaps with another tier → peering breaks.
- New tier's backend `key` copied from the sibling → two tiers writing one state file; the first apply after that silently destroys the other tier's resources.
- Provider left unconstrained → the next `terraform init` picked up a new major and the reviewed plan was not the applied plan.
- Backup configured but never restored → silent failure.
- Observability tooling configured but log volume hits free-tier ceiling silently.

## Related

- `audit-iam` — verify the IAM scoping after apply.
- `cost-audit` — verify the cost surface after first month.
- `tf-plan-review` skill — pre-apply review.
- `multi-region` pattern — when this tier needs DR / multi-region.
- `@deployment-engineer` agent — deploys to this tier.
- `@platform-engineer` agent *(devops pack)* — writes Phase 4 when the devops pack is installed; without it, `HANDOFF UNROUTED (devops not installed)` and the main session writes.
