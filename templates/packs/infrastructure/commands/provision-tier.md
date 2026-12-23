---
description: "Use to write the infrastructure code of a new environment (dev, staging, production, disaster recovery, a new region, one customer), copying the closest existing one: state, identity, backups, alerts, tags and a cost ceiling from the first day. Writes files; never applies them."
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
disable-model-invocation: true
---

# /provision-tier

**The closest existing environment is the convention**: a new production region copies production, a new dev copies dev, disaster recovery copies production. Same modules, same argument shape, same tags. Every value that differs says so: `# diverges from staging: dev, smaller`. Never copy production's sizes into something smaller in silence.

No environment to copy: this one becomes the model. Ask for one or a yes, as the project's `askPolicy` says ([`ask-policy.md`](../../../snippets/ask-policy.md)); `@infra-architect` and `tf-plan-review` read it. **The apply is always the user's step.**

## 1. Facts

Purpose, provider and regions, load and data size, compliance limits, shared or one customer, the IaC tool. From the sibling: modules and their order, tags, address ranges, sizes, zones, backup retention, the CI role, where logs and alerts go. Compliance decisions in `ai/decisions/`. Ask once for what is missing.

It covers: network, compute, data, identity, secrets, logs, metrics and alerts, DNS and TLS, CDN and WAF, backup and recovery, cost.

## 2. Who writes

`@platform-engineer` writes the files, once, with a [brief](../../../snippets/delegation-brief.md): the facts, the sibling, the paths and § 3 by name. Later findings go back to it. Not installed: print `HANDOFF UNROUTED (devops not installed) — @platform-engineer; written by the main session` and write them yourself.

## 3. What it must hold

Stop, do not plan, when one of these fails:

1. **State:** its own backend key, encrypted and locked (`use_lockfile = true`; `dynamodb_table` alone is deprecated). A key copied from the sibling lets one environment destroy the other.
2. **Versions:** engine and providers constrained as the repository does, `.terraform.lock.hcl` committed.
3. **Every module the sibling calls**, or `# omitted: <reason>`. Alerts, observability, secrets, identity and backups are not optional.
4. **Tags** on everything, the sibling's full set, from the first apply.
5. **Address range** that overlaps no network it is or will be joined to (`network-exposure-audit` §2).
6. **Compute** with a minimum and a maximum, sized for this environment.
7. **Data:** backups with retention (`THR-BACKUP-RETENTION`), a copy outside this environment's own state and bucket, deletion protection and a final snapshot, and one alert per store.
8. **Identity:** no `*:*` except a named break-glass role. CI signs in with OIDC; no long-lived keys.
9. **Secrets** in a manager, never a literal in a file.
10. **Certificates** that renew themselves, with an alert before they end.
11. **A cost ceiling that can be stated**: every maximum × its unit, plus the fixed part (NAT, balancers, control plane, databases). Budget and anomaly alerts set against it.

```hcl
terraform {
  required_version = "~> 1.16"      # copy the repository's own constraint
  backend "s3" {
    bucket       = "<state-bucket>"
    key          = "staging/terraform.tfstate"
    region       = "<region>"
    encrypt      = true
    use_lockfile = true
  }
}
module "rds" {
  source                = "../../modules/rds"
  identifier            = "staging-app"
  instance_class        = "db.t4g.medium"   # diverges from prod: less load
  multi_az              = false             # diverges from prod: an outage here is acceptable
  backup_retention_days = 7
  deletion_protection   = true
  tags                  = local.tags
}
```

## 4. Check before the apply

- On the new files and the modules they call, offline: `iac-state-scan`, `iac-lifecycle-scan` with its plan lane, `dr-audit`, `iac-cost-scan`. No row, or each is fixed.
- **The real plan is the user's or CI's:** `terraform plan -out=tfplan -detailed-exitcode && terraform show -json tfplan > tfplan.json`. Run it yourself only on a backend, workspace and profile they confirm in this session.
- `tf-plan-review` on that file. **BLOCK stops here.**
- The ceiling is priced from a bill line or a dated price page (finops, when installed), never from memory. State the assumptions.

Then: `ai/runbooks/tier-<name>.md` (deploy, common work, who to call), `ai/architecture.md`, the CI job, an ADR in `ai/decisions/` for what is not standard, one line in `ai/dynamic/changelog.md`.

## 5. Output

```
## /provision-tier: <name>, <provider, region>
Files: <path>   mirrored: <sibling>   resources: <n> in <n> modules
Status: PROVISIONED, NOT VALIDATED
Checked before apply: <each check of section 4: rows, verdict>
Worst case per month: <quantities>, $<N> (<source, date, assumptions>)
For the operator, after the apply:
- [ ] apply finished, nothing half made
- [ ] a small service reachable through the whole path, from DNS to database
- [ ] a real log line and a real metric arrived
- [ ] one alert fired on purpose, and reached the right people
- [ ] a restore done into a scratch place
- [ ] access analyzer clean, tags on live resources complete, budget alerts active
```

It stays **PROVISIONED, NOT VALIDATED** until a person confirms that list; never tick it yourself.

See also `ai/patterns/multi-region.md`, `/audit-iam` after the apply, `/cost-audit` after the first month, `@deployment-engineer` for the first deploy.
