---
name: multi-region
description: "Pattern: running in more than one region (active-passive, active-active, tenants per region), when it pays, what each kind of store needs, and how often failover is drilled."
kind: ai-pattern
pack: infrastructure
---

# Pattern: Multi-region

> **Hard rule.** A second region is a forced choice (disaster recovery, residency, latency, capacity), never a default. Failover that was never drilled does not exist: drill it at least quarterly and record the measured RTO and RPO. Each replicated store has a declared conflict policy; silent last-write-wins on two-way replication is forbidden.

**Use it** when a contract or regulator demands survival of a region outage, when law keeps some tenants' data in a place, or when an edge cache in front of one region is not enough.
**Do not** while no backup restore has been proved: fix one region first. More regions multiply an untested recovery.

**Cite, or halt**
- The last successful drill record, with date and measured RTO/RPO. Older than `THR-BACKUP-DRILL-AGE` is a halt.
- The conflict policy of every replicated store, as `path:line`.
- The projected cost of traffic between regions, before active-active: it can exceed compute.
- The failover runbook, `ai/runbooks/failover-<region>.md`.

> **Project-specific block** (filled at setup from `.claude/_extracted-codebase.md § Infrastructure`)
>
> - **Current topology**: `<single-region | active-passive | active-active | per-region tenants>`
> - **Primary region**: `<region>` · **Secondary**: `<list>`
> - **RTO target**: `<minutes>` · **RPO target**: `<minutes>`
> - **Cutover mechanism**: `<DNS / health check / BGP / app-level>`
> - **Last DR drill**: `<date>`

## Does it pay

1. Cost of one hour of region outage: lost revenue, penalties, churn. From finance.
2. Expected outage hours a year, from the provider's incident history for these regions, not its SLA.
3. The standing extra cost, paid every month: about 1.5-2x for active-passive, 2-3x for active-active.

It pays when (1) × (2) exceeds (3). Usually it does not, and the answer is several zones in one region with backups that have been restored. For slow pages far away, try the edge cache first.

## Three shapes

| Shape | Fits | RTO / RPO | Where it goes wrong |
|---|---|---|---|
| Active-passive | recovery | minutes to hours / the replication lag | never drilled; lag not alarmed; sessions lost at failover; the passive side cannot scale up in time |
| Active-active | latency, capacity | seconds to minutes / the lag | two writers on one row; hot paths that call across regions; a region that cannot take 100% alone |
| Tenants per region | residency, small blast radius | that region's restore time / its backup RPO | moving a tenant; search and reports across tenants; a backup or log copied out of the region |

## Each kind of store

- **Relational**: one writer; the other region holds a replica that can be promoted. An unplanned failover loses whatever had not replicated, so the RPO **is** the lag: measure it and alarm on it. A planned switchover loses nothing on engines that support it (Aurora Global Database documents this). Read the engine's page before quoting a number.
- **Multi-writer stores** (DynamoDB global tables, Cassandra, Cosmos DB): the conflict rule is built in. Name it and check it fits the data.
- **Cache, sessions, rate limits, idempotency keys**: decide what losing each one does. A "stateless" app usually still has these four.
- **Queues and jobs**: producer and consumer in the same region; decide what happens to messages left in the lost one.
- **Files**: cross-region replication is not a backup, since deletes and bad writes can replicate too. Whether it meets a residency law is for the lawyer.
- **Traffic**: health-checked DNS or an anycast entry. DNS cutover takes at least the record's TTL.

## Example: the lag alarm

```hcl
resource "aws_cloudwatch_metric_alarm" "replica_lag" {
  alarm_name          = "global-db-replication-lag"
  namespace           = "AWS/RDS"
  metric_name         = "AuroraGlobalDBReplicationLag"
  dimensions          = { DBClusterIdentifier = var.secondary_cluster_id }
  statistic           = "Maximum"
  period              = 60
  evaluation_periods  = 5
  comparison_operator = "GreaterThanThreshold"
  threshold           = var.rpo_seconds * 1000 # the metric is in milliseconds
  treat_missing_data  = "breaching"            # no data means nobody knows the RPO
  alarm_actions       = [var.oncall_topic_arn]
}
```

## DR drill cadence

| When | Drill |
|---|---|
| Quarterly | Restore a backup to a new instance and check the data (measures RPO) |
| Quarterly | Run the failover in staging (measures RTO) and write down the gaps |
| Yearly | Real cutover to the second region for at least one hour |
| After each architecture change | Prove the plan still holds |

Related: `dr-audit` § 8 (copies in a second region or account), § 9 (RPO/RTO arithmetic), § 11 (drill age).
