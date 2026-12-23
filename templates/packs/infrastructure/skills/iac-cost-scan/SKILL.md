---
name: iac-cost-scan
description: "Use when asked what the infrastructure code will make us pay for, why the cloud bill grows, or to check NAT gateways, logs kept for ever, gp2 disks, idle addresses, autoscaler limits or missing budgets in Terraform, CloudFormation or Kubernetes. Counts quantities; never prints a price."
kind: skill
pack: infrastructure
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: iac-cost-scan

Code says **how much** will be used, never what it costs. This skill counts and hands over: finops `candidate-pricing` prices the rows when that pack is installed, else `/cost-audit`.

**The one line shape. Nothing else carries a number, and no `$` ever appears**, not from memory, a runbook or infracost:

```
<file:line> · <class> · <env> · <quantity> × <unit> (price key: <provider> · <service> · <billing dimension> · <region>) = <per-hour or per-month expression>
```

Quantity is read (`count`, `max_size`, GB, a node pool's max in a runbook); an unknown value stays a symbol with the file that settles it. A month is 730 h, written out. A row is never a "saving".

Report a row when the resource is **deployed** and runs all month, the quantity is real, and nothing already bounds it (a lifecycle rule, an organisation budget, a scale-down schedule, a load-tested limit, written temporary sizing).

## Run it

`bash scripts/iac-cost-scan.sh <root>` from this skill's folder. With `SCAN=<folder>` it also reads `plan.json` (the offline plan, `iac-lifecycle-scan` "Plan lane") and the render from `k8s-render-scan`. The number that opens a group is the class.

Without Bash: read every root, module, HPA and runbook create line; ask the thirteen questions of **each environment**, since the small one often copies the large one.

## Classes

§3 and §8 are **findings**. The others are **candidates**: medium for §1, §4, §5, §7, §10, §12, §13; low for §2, §6, §9, §11.

### 1. NAT gateways
One per zone outside production; S3 or DynamoDB traffic through NAT with no gateway endpoint. Per zone in production is meant; a regional NAT gateway exists since 2025-11.

### 2. Traffic between zones
App and database pinned to different zones, cross-zone balancing, Kafka clients with no rack. Often the price of staying up: say so. GB come from flow logs.

### 3. Logs kept for ever
A log group with no `retention_in_days` (0 = never expires); a Lambda with no declared `/aws/lambda/<name>` group (created with no limit); flow logs, API Gateway, RDS exports, `awslogs-create-group`, GCP and Azure log buckets. Name them **one by one**. Medium.

### 4. Disk class
`gp2`, `aws_ebs_volume` with no `type` (gp2), RDS `storage_type` unset, io1 or io2 with no measured need.

### 5. Idle addresses and disks
An `aws_eip` with no instance, interface, association or NAT; a volume with no attachment. NAT addresses are attached by `allocation_id`: never a row. A DigitalOcean cluster without `destroy_all_associated_resources` leaves balancers and volumes billing.

### 6. Instance size
Very large or old classes. A static size proves nothing: never more than a candidate. DigitalOcean `ha` unset: read the locked provider's docs.

### 7. Object lifecycle
Versioning with no `noncurrent_version_expiration`; no `abort_incomplete_multipart_upload`; ageing data that never moves.

### 8. No ceiling
An autoscaler with no maximum, or one nobody tested (`THR-SCALE-CEILING`): ASG `max_size = 1000`, Cloud Run with no `max_instance_count` (100), KEDA with no `maxReplicaCount` (100), Aurora Serverless, DynamoDB. In Kubernetes, `max × requests` against the quota or node pool. Medium; high when it faces the internet or a retry loop. In front of a small database the finding is `serverless-reliability-scan` §5: one line, credited there.

### 9. Metric resolution
10 or 30 second periods, detailed monitoring on every instance, with no alert that needs it.

### 10. DynamoDB mode
Large fixed `PROVISIONED` capacity (the default mode) with no autoscaling.

### 11. Load balancers
One per service or environment; one with no targets. The ingress controller's own is meant.

### 12. No budget
No budget or anomaly monitor in any root. With finops installed, `guardrail-scan` §1 owns this: do not grade it. An organisation budget may live elsewhere: Unconfirmed until read. DigitalOcean budgets cannot be code.

### 13. Engine past support
Enrolled in paid extended support by default (`engine_lifecycle_support` unset). Needs the provider's dated calendar, else Unconfirmed.

## Prove it

Shapes: [`serverless-and-cost.md`](../../../../snippets/proof-oracles/serverless-and-cost.md) V260 (logs), V261 (ceilings). Settled cases: [`precedents/infrastructure.md`](../../../../snippets/precedents/infrastructure.md) § 15 to § 28, § 47, § 51, § 52.

- The value **and** the default it inherits, at the version in the lock file. A plan scan shows retention as 0 and passes; the file shows the key absent.
- Offline only: no cloud credentials, unset `AWS_*`, `GOOGLE_APPLICATION_CREDENTIALS`, `AZURE_*`, `DIGITALOCEAN_ACCESS_TOKEN`. The bill and the live list are `/cost-audit`'s.
- Scanner rules that raise cost (a year of logs, more replicas) are policy, not cost faults.
- §3 and §8 are read again by `@infra-reviewer` ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, tag `self-verified`.

Neighbours: whether a bucket must be versioned `dr-audit` §7; engine upgrades `dr-audit` §5; orphans from `removed {}` `iac-lifecycle-scan` §3; autoscaler shape `k8s-availability-scan` §4; Loki or Prometheus retention observability.

## Output

```
<file:line>  medium  §3 logs  <group> never expires: stored GB × GB-month (price key: aws · CloudWatch Logs · storage · eu-west-1), grows every month. Fix: retention_in_days = <number its use needs>; shortening lowers it
Candidates (unpriced, for <finops | /cost-audit>): <one line each, in the shape above>
§1 1 candidate · §3 2 found · … · not run: <why>
```

All thirteen classes get a state. "No cost issues" needs all of them.
