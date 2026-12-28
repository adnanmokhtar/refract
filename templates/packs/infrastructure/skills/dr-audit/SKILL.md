---
name: dr-audit
description: "Checks whether each data store can be restored: backups, retention, point-in-time recovery, copies the app can delete, RPO and RTO, Velero, pgBackRest, restore drills. Verdict READY or BLOCK. Not deletion guards (iac-lifecycle-scan)."
kind: skill
pack: infrastructure
allowed-tools: [Read, Grep, Glob, Bash]
---

# dr-audit

One question for **each** store: can it be restored to a point inside its objective, from a copy that the same failure did not also take?

A finding needs a **deployed** store (code, a rendered manifest, or a create line in a runbook) that is a **system of record** (a cache with a written rebuild path is not; a queue or session store holding the only copy is), **no control** (the provider's own backup, a module default, a second copy elsewhere), and both ends of the claim cited.

## Run it

`bash scripts/dr-audit.sh <root>` from this skill's folder. The number that opens a group is the class.

Without Bash, or few stores: read every database, cache, bucket, volume, backup job, Velero or operator object, runbook and compose file. **Write the store table first, one row per store, runbook stores included, then fill every column.** An empty cell is where the finding is.

## Classes

- **§1 Backups and retention** (high): none; `backup_retention_period = 0`; `snapshot_retention_limit = 0`; retention under 7 days or under the time it takes to notice bad data (`THR-BACKUP-RETENTION`): a Velero `ttl: 72h`, `find -mtime +3 -delete`.
- **§2 Point-in-time recovery** (high when the objective is tighter than the backup interval, else medium): DynamoDB, Cloud SQL or RDS with only snapshots.
- **§3 One node** (medium): `multi_az = false`, `ZONAL`, one cache node, `--num-nodes 1`, operator `instances: 1`, with no measured promotion steps. A standby is never a backup.
- **§4 Storage growth** (medium): no `max_allocated_storage` (or `auto_grow_enabled`) and no free-space alert.
- **§5 Upgrades** (medium): `apply_immediately = true` in production; an engine past its end of support.
- **§6 A cache that is the only copy** (medium; high when the work exists nowhere else): BullMQ, Sidekiq, Celery or sessions on a Redis with no persistence and no snapshot.
- **§7 Buckets** (medium): user or system data with no versioning, so an overwrite is final. Safe: logs and derived files meant to expire.
- **§8 Who can reach the copies** (high when something other than the backup writer can remove the only copy). **Name every identity that touches the backups (the app, the backup job, CI) and what each may do.** Backups in the bucket the app writes to; an app key that can change the bucket's policy or lifecycle, or delete; the only copy in the same account; no vault lock, or GOVERNANCE mode, which can be lifted. Safe: another account or project, a write-only backup identity, expiry by a lifecycle rule, compliance lock.
- **§9 The arithmetic** (high when it misses): `<store> · objective · mechanism · worst loss · restore time · verdict`, every number with its source. A daily snapshot against a 15-minute RPO is 24 hours. No declared objective: `blocked (no declared objectives)`; never invent one, and a template's example is not one. Replication never meets an RPO by itself.
- **§10 Backups that hold no data** (high): Velero with `snapshotVolumes: false` and no file backup on a namespace with claims; `archive_command = '/bin/true'` or one ending `|| true` (**critical**); a CNPG cluster with no `backup:` or plugin and no `ScheduledBackup`; self-run etcd with no snapshot.
- **§11 A restore somebody did**: the record needs the archive or job id, a **new** target, row counts or checksums, the time it took, and a date within 90 days (`THR-BACKUP-DRILL-AGE`), from the **same copy** §8 relies on. No drill, or a stale one: high, and the store is BLOCK. Only the id missing: low.
- **§12 One destroy takes everything** (critical; high for one host): a store and its backups in one root; `skip_final_snapshot`, `delete_automated_backups`; the key that opens the backups deletable in under 30 days (`THR-KMS-WINDOW`); one host with a local volume and no copy elsewhere. The store's own guards are `iac-lifecycle-scan` §7: one finding per line, credited there.

One step down on a deployed non-production store; Hardening when nothing deploys it; written temporary sizing with an end date is `accepted-risk`.

## Proof

Shapes: [`backups-and-deletion.md`](../../../../snippets/proof-oracles/backups-and-deletion.md) V250 to V254. Settled cases: [`precedents/infrastructure.md`](../../../../snippets/precedents/infrastructure.md) § 16 to § 18, § 21, § 29, § 37, § 38, § 45, § 47, § 59.

- In files: both ends, for example the backup job's destination **and** the app's bucket setting. `terraform test` with a mock provider, on a copy, for a value.
- Live reads only on a profile or context **the user confirmed in this session**, named in the command: else `NO-DATA(<profile>)`. Before any cloud or cluster tool: an empty `KUBECONFIG`, `AWS_*` unset.
- **Never** apply, destroy, restore, delete or write a policy on anything but a scratch copy.
- Provider attributes for DigitalOcean, Hetzner and Fly come from their docs at the locked version, never from memory: else Unconfirmed with the setting to read.
- A high finding is read again by `@infra-reviewer` ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, tag it `self-verified`.

Neighbours: public buckets, IAM breadth, database TLS security `iac-scan`; cost of retention `iac-cost-scan`; the backup job's own schedule and egress `k8s-wiring-scan` §3, §5; compose restarts devops `compose-scan`; pool and replica lag database `connection-config-scan`. Objectives are declared in `ai/patterns/multi-region.md`.

## Output

```
| Store | Env | Created at | Backup | PITR | Retention | Outside blast radius | Immutable | Writer can delete | RPO/RTO | Last drill | Verdict |

<file:line>  high  §8 writer can delete  <store, which identity, what it can do, what is lost>. Fix: <change>. Proof: <both ends | unconfirmed: command>
§1 checked (3 stores) · §9 blocked (no declared objectives) · … · not run: <why>
Verdict: BLOCK (<n> production stores: §…) | READY | READY, unverified: §9 blocked
```

**READY** needs, per production store: a backup (§1), PITR or an RPO met another way (§2, §9), a copy its writer cannot delete outside the blast radius (§8), a complete drill (§11), and backups that survive a destroy (§12). Anything less is **BLOCK**. All twelve classes get a state.
