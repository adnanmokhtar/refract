---
name: multi-region
description: "Pattern: running in more than one region (active-passive, active-active, tenants per region), when it pays, what each kind of store needs, and how often failover is drilled."
kind: ai-pattern
pack: infrastructure
---

# Pattern: Multi-region

> **Hard rule.** A second region is a forced choice (disaster recovery, residency, latency, capacity), never a default. Failover that was never drilled does not exist: drill it at least quarterly and record the measured RTO and RPO. Each replicated store has a declared conflict policy; silent last-write-wins on two-way replication is forbidden.

Not while no backup restore has been proved: more regions multiply an untested recovery.

**Cite, or halt:** the last successful drill with its date and measured RTO/RPO (older than `THR-BACKUP-DRILL-AGE` halts) · the conflict policy of every replicated store, as `path:line` · the projected cost of traffic between regions, before active-active: it can exceed compute · the runbook `ai/runbooks/failover-<region>.md`.

> **Project-specific block** (filled at setup from `.claude/_extracted-codebase.md § Infrastructure`)
>
> - **Current topology**: `<single-region | active-passive | active-active | per-region tenants>`
> - **Primary region**: `<region>` · **Secondary**: `<list>`
> - **RTO target**: `<minutes>` · **RPO target**: `<minutes>`
> - **Cutover mechanism**: `<DNS / health check / BGP / app-level>`
> - **Last DR drill**: `<date>`

## Does it pay

Cost of an outage hour (from finance) × expected region-outage hours a year (from the provider's incident history, not its SLA), against the standing cost: about 1.5-2x for active-passive, 2-3x for active-active. Usually it does not, and the answer is several zones in one region with restored backups. For slow pages far away, the edge cache first.

## Three shapes

| Shape | Where it goes wrong |
|---|---|
| Active-passive | lag not alarmed; sessions lost at failover; the passive side cannot scale up in time |
| Active-active | two writers on one row; hot paths that call across regions; a region that cannot take 100% alone |
| Tenants per region | moving a tenant; search and reports across tenants; a backup or log copied out of the region |

## Each kind of store

- **Relational**: an unplanned failover loses whatever had not replicated, so the RPO **is** the lag. Alarm on it, with **missing data treated as breaching**: no data means nobody knows the RPO. Aurora's `AuroraGlobalDBReplicationLag` is in milliseconds. A planned switchover loses nothing where the engine documents it.
- **Multi-writer stores** (DynamoDB global tables, Cassandra, Cosmos DB): the conflict rule is built in. Name it and check it fits the data.
- **Cache, sessions, rate limits, idempotency keys**: a "stateless" app usually has these four. Decide what losing each one does.
- **Queues**: decide what happens to messages left in the lost region.
- **Files**: replication is not a backup, since deletes and bad writes can replicate too. Whether it meets a residency law is for the lawyer.
- **Traffic**: DNS cutover takes at least the record's TTL.

## DR drill cadence

Quarterly: restore a backup to a new instance and check the data (RPO), and run the failover in staging (RTO). Yearly: a real cutover for at least one hour. After each architecture change: prove the plan still holds.

Checks: `dr-audit` § 8, § 9, § 11.
