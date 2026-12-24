# Proof oracles: infrastructure, deletion safety and backups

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

### V249. Deletion safety (IV-1): test + guard proof (`iac-lifecycle-scan` §7; `dr-audit` §12 corroborates)

- TF `prevent_destroy` (+ Tofu `= var.x`); provider `deletion_protection` / `deletion_protection_enabled` / `enable_deletion_protection`; Cloud SQL TF flag **and** `settings.deletion_protection_enabled`
- CFN `DeletionPolicy` + `UpdateReplacePolicy` + stack termination protection; CDK `RemovalPolicy.DESTROY`, `autoDeleteObjects: true`; Pulumi `protect: false` / `retainOnDelete`; a rendered StorageClass `reclaimPolicy: Delete` under system-of-record PVCs
- `force_destroy` / `force_delete` / azurerm purge features; `skip_final_snapshot` / `final_snapshot_identifier` / `final_backup_config` / EBS `final_snapshot`; `delete_automated_backups = true`; KMS `deletion_window_in_days` < `THR-KMS-WINDOW` on a data key
- the module default that reaches prod (precedents § 18 flip); DigitalOcean / Hetzner / other provider equivalents only where the provider has the attribute at the locked version [K?]
- backups inside the destroyable state (R11)
- pass: `terraform test` asserts `== true` per spelling; a forced replacement fails `plan` with the guard; cfn-lint `--include-checks I` reports no `I3011`; a staging destroy drill leaves the backups and final snapshot in place

### V250. Backups and PITR (IV-2): test + describe (`dr-audit` §1–§7)

- RDS instance (`backup_retention_period` doc default 0: assert on the plan value [K?]), Aurora cluster (default 1 day), DocDB, Neptune, Redshift, ElastiCache / MemoryDB, DynamoDB PITR (+ global-table replicas), Cloud SQL backup + PITR + `transaction_log_retention_days`, Azure PG / MySQL flexible (`backup_retention_days`; geo-redundant **at create**), Cosmos continuous, EBS (DLM / AWS Backup selection), EFS backup policy, S3 versioning + noncurrent expiry + multipart abort (DATA-09)
- retention ≥ `THR-BACKUP-RETENTION` (discovery lag; Velero default TTL 720 h); DATA-03 single-AZ prod store; DATA-04 storage growth uncapped (`max_allocated_storage` unset); DATA-07 `apply_immediately = true`, an EOL major on Extended Support; DATA-08 a cache used as a store (precedents § 29)
- the managed provider's own window vs the repo's logical dumps, per store
- pass: `terraform test` holds retention and PITR for every store type present; the live describe on a confirmed profile agrees (else `NO-DATA(<profile>)`)

### V251. Immutability and writer-can-delete: deny simulation (`dr-audit` §8)

- R3 backups in the app's own bucket, account or project (the backup Job's `s3://` / `gs://` / `az://` URI or `BACKUP_*_URI` equals the app's upload bucket); DATA-10 copies inside the prod blast radius
- R4 no Object Lock, or **governance** mode (precedents § 38); no vault lock; R5 the writer or the app key can delete, overwrite or re-policy backups
- every identity that touches the backups: the app role, the backup role, a CI deploy role
- pass: `iam simulate-principal-policy` (or the provider's key-scope listing) **denies** delete and policy changes for each identity; `get-backup-vault-lock-configuration` shows compliance mode (the exposure chain over the backup prefix is security's)

### V252. RPO arithmetic (R1): written-out table (`dr-audit` §9)

- each store's schedule × retention × discovery lag × replication delay against the declared RPO and RTO (`ai/runbooks/*restore*`, ADRs, the multi-region block)
- no declared table → `blocked (no declared objectives)`, which forces GO-UNVERIFIED; an objective is never invented
- pass: every store's worst-case loss window and restore time fit its declared objective, with the arithmetic written out

### V253. Restore evidence (R10) and off-host backups (C7): restore record (`dr-audit` §11, §12)

- a drill record with a job id, a **new** target, a row-count or checksum diff, a measured duration against RTO and a date within `THR-BACKUP-DRILL-AGE`; each stateful store type (managed DB, operator Postgres, PV, object store, Redis with persistence, etcd)
- R11 backups that survive `terraform destroy` of the stack; C7 a single host with no off-host copy
- pass: the record carries every evidence field of `THR-BACKUP-DRILL-AGE`, or a restore to scratch produces them; a store with no drill is a BLOCK finding, not an unchecked row

### V254. Operator backups: tool checks (`dr-audit` §10)

- R6 Velero `snapshotVolumes: false` or no file-system backup on a namespace with PVCs (precedents § 37); R7 WAL archiving that lies (`archive_command` that always succeeds, `pgbackrest` stanza unchecked, `repo1-retention-full` unset); R8 CNPG / zalando cluster with no backup stanza (CNPG in-tree `barmanObjectStore` deprecated since 1.26; zalando `logical_backup_s3_retention_time` empty keeps everything); R9 self-managed etcd without snapshots (managed control planes are precedents § 37)
- pass: `pgbackrest --stanza=<s> check` passes and `pg_stat_archiver.failed_count` stays 0; `velero backup describe <b> --details` lists PV data; `kubectl cnpg status` on a scratch cluster shows a completed backup; `etcdutl snapshot status` reads the snapshot
