#!/usr/bin/env bash
# dr-audit.sh [root]: stores, their backups, who can delete them, objectives, drills and destroy paths
# Every row is a candidate, never a finding. The number that opens a group is the class (§) in SKILL.md.
# An rg error on stderr means that search did not run: count it NOT-RUN, never zero hits. Reads only. bash 3.2 and later.
SK="$(cd "$(dirname "$0")/../.." && pwd)"   # the folder that holds the sibling skills
[ -n "${SCAN:-}" ] && SCAN="$(cd "$SCAN" && pwd)"
cd "${1:-.}" 2>/dev/null || { echo "NOT-RUN: no such folder: $1" >&2; exit 2; }
command -v rg >/dev/null 2>&1 || { echo "NOT-RUN: ripgrep (rg) is not installed. Nothing was searched: read the files with the questions in SKILL.md."; exit 2; }

SCAN="${SCAN:-$(mktemp -d "${TMPDIR:-/tmp}/dr-audit.XXXXXX")}"
X=(-g '!**/node_modules/**' -g '!**/.terraform/**' -g '!**/cdk.out/**' -g '!**/vendor/**' -g '!**/.git/**' -g '!**/CHANGELOG.md'
   -g '!**/{test,tests,testdata,__tests__,fixtures,examples,example}/**' -g '!**/*_test.go' -g '!**/*.{spec,test}.*' -g '!**/{locales,i18n,translations}/**')
CFG=(-g '*.{tf,tofu,tfvars,hcl,yaml,yml,json,template,conf,env,sh,toml}' -g 'Makefile' "${X[@]}" -g '!**/{package,package-lock,tsconfig,composer}*.json')
TF=(-g '*.{tf,tofu}' "${X[@]}"); DOC=(-g '*.{md,mdx,adoc,txt}' "${X[@]}")    # runbooks and ADRs ARE read here
LS="${LS:-$SK/iac-lifecycle-scan/scripts}"   # blocks.awk ships with iac-lifecycle-scan (this pack); one splitter for every absence check
[ -f "$LS/blocks.awk" ] || echo "blocks.awk missing at $LS: every lacks row below is blocked, never 0 hits" >&2
lacks(){ rg --files -0 "${TF[@]}" . | xargs -0 -r awk -v K=resource -v T="$1" -v NEED="$2" -f "$LS/blocks.awk"; }

# 0. Inventory: one store = one matrix row. TF, CFN, CDK/Pulumi, operators and PVCs, compose, runbook create lines.
echo '# 0 Inventory: one store = one matrix row. TF, CFN, CDK/Pulumi, operators and PVCs, compose, runbook create lines.'
rg -n --pcre2 "${TF[@]}" '^\s*resource\s+"(aws_(db_instance|rds_cluster|docdb_cluster|neptune_cluster|redshift_cluster|dynamodb_table|elasticache_replication_group|memorydb_cluster|efs_file_system|ebs_volume|s3_bucket)|google_(sql_database_instance|alloydb_cluster|spanner_instance|storage_bucket|redis_instance|filestore_instance)|azurerm_(postgresql_flexible_server|mysql_flexible_server|mssql_database|cosmosdb_account|storage_account|redis_cache)|digitalocean_(database_cluster|spaces_bucket|volume)|hcloud_volume)"\s+"' .
rg -n --pcre2 "${CFG[@]}" '^\s*Type:\s*["\x27]?AWS::(RDS::DB(Instance|Cluster)|DynamoDB::(Global)?Table|ElastiCache::ReplicationGroup|S3::Bucket|EFS::FileSystem|EC2::Volume|DocDB::DBCluster|Neptune::DBCluster|MemoryDB::Cluster)\b' .
rg -n --pcre2 -g '*.{ts,js,py,go,java,cs}' "${X[@]}" '\bnew\s+(rds\.Database(Instance|Cluster)|dynamodb\.Table(V2)?|s3\.Bucket|efs\.FileSystem|aws\.rds\.(Instance|Cluster)|aws\.dynamodb\.Table|aws\.s3\.Bucket(V2)?|gcp\.sql\.DatabaseInstance)\(' .
rg -n --pcre2 "${CFG[@]}" '^kind:\s*(StatefulSet|PersistentVolumeClaim)\b|^apiVersion:\s*(postgresql\.cnpg\.io|acid\.zalan\.do|postgres-operator\.crunchydata\.com|pxc\.percona\.com|psmdb\.percona\.com|mysql\.oracle\.com)/' .
rg -n --pcre2 -g '*compose*.y*ml' "${X[@]}" '^\s*image:\s*["\x27]?(docker\.io/)?(library/|bitnami/)?(postgres|postgresql|postgis/postgis|mysql|mariadb|mongo|mongodb|redis|valkey/valkey|elasticsearch|minio/minio)[:@"\x27\s]' .
rg -n --pcre2 -g '*.{sh,mk}' -g 'Makefile' "${DOC[@]}" '\b(doctl\s+databases\s+create|doctl\s+compute\s+volume\s+create|aws\s+rds\s+create-db-(instance|cluster)|aws\s+s3\s+mb|aws\s+s3api\s+create-bucket|s3cmd\s+mb|gcloud\s+sql\s+instances\s+create|az\s+(postgres|mysql)\s+flexible-server\s+create|hcloud\s+volume\s+create)\b' .

# 1–6. Values: backups off or short, PITR off, single-AZ, apply_immediately, Extended Support (TF + CFN); then R2 retention spellings.
rg -n --pcre2 "${CFG[@]}" '^\s*(backup_retention_period|snapshot_retention_limit|backup_retention_days|transaction_log_retention_days)\s*=\s*[0-6]\b|^\s*(point_in_time_recovery_enabled|binary_log_enabled)\s*=\s*false|^\s*(multi_az|automatic_failover_enabled)\s*=\s*false|^\s*availability_type\s*=\s*"ZONAL"|^\s*num_cache_clusters\s*=\s*1\b|^\s*apply_immediately\s*=\s*true|^\s*engine_lifecycle_support\s*=|^\s*(BackupRetentionPeriod:\s*["\x27]?[0-6]["\x27]?|MultiAZ:\s*false|PointInTimeRecoveryEnabled:\s*false)\s*$' .
rg -n -U --pcre2 "${CFG[@]}" 'backup_configuration\s*\{\s*enabled\s*=\s*false' .
rg -n --pcre2 "${CFG[@]}" '^\s*ttl:\s*["\x27]?(\d{1,2}h|1[0-5]\dh|16[0-7]h)|\bdelete_after\s*=\s*[1-6]\b|repo\d-retention-full\s*=\s*1\b|retentionPolicy:\s*["\x27]?[1-6]d|logical_backup_s3_retention_time:\s*["\x27]{2}|\bfind\s[^\n]*-mtime\s+\+[0-6]\b[^\n]*-delete' .
# 2, 4, 6. Absence, block-aware: no PITR, no storage cap, no snapshots on a replication group.
lacks 'aws_dynamodb_table' 'point_in_time_recovery'; lacks 'google_sql_database_instance' 'point_in_time_recovery_enabled *= *true|binary_log_enabled *= *true'
lacks 'aws_db_instance' 'max_allocated_storage'; lacks 'aws_elasticache_replication_group' 'snapshot_retention_limit *= *[1-9]'

# 7. Bucket ↔ versioning join (DATA-09), then noncurrent expiry / multipart abort presence.
echo '# 7 Bucket ↔ versioning join (DATA-09), then noncurrent expiry / multipart abort presence.'
rg -o -U --no-filename --pcre2 "${TF[@]}" -r '$1' 'resource\s+"aws_s3_bucket_versioning"\s+"[^"]+"\s*\{[^}]*?\bbucket\s*=\s*aws_s3_bucket\.([A-Za-z0-9_-]+)' . | sort -u > "$SCAN/versioned.txt"
rg -n -o --pcre2 "${TF[@]}" '^\s*resource\s+"aws_s3_bucket"\s+"\K[A-Za-z0-9_-]+' . \
  | awk -F: -v V="$SCAN/versioned.txt" 'BEGIN { while ((getline l < V) > 0) v[l] = 1 } !($3 in v) { print $1 ":" $2 ": bucket " $3 " has no aws_s3_bucket_versioning" }'
rg -n --pcre2 "${TF[@]}" '^\s*(noncurrent_version_expiration|abort_incomplete_multipart_upload)\b' .

# 8a. Where backups go: URIs and destination settings. 8b. Where the app writes files. 8j. The join: a shared bucket is R3.
echo '# 8a Where backups go: URIs and destination settings. 8b. Where the app writes files. 8j. The join: a shared bucket'
rg -n --pcre2 "${CFG[@]}" '\b(s3|gs|az|r2|b2)://[A-Za-z0-9][A-Za-z0-9.${}_-]*|^\s*(-\s*name:\s*|export\s+|--from-literal=)?["\x27]?(BACKUP|PGBACKREST|WALG|WALE|RESTIC|BORG|LITESTREAM)_\w*(URI|BUCKET|REPO(SITORY)?|PREFIX|DEST\w*)\b|^\s*repo\d-(s3|gcs|azure)-bucket\s*=|^\s*bucket:\s*\S+' .
rg -n -A1 --pcre2 "${X[@]}" '\b(?:AWS_S3|S3|SPACES|GCS|R2|UPLOADS?|MEDIA|FILES?|STORAGE|ASSETS|ATTACHMENTS?)_BUCKET(_NAME)?\b["\x27]?\s*[:=]|name:\s*["\x27]?(?:AWS_S3|S3|SPACES|GCS|R2|UPLOADS?|MEDIA|FILES?|STORAGE|ASSETS|ATTACHMENTS?)_BUCKET(_NAME)?\b' .
rg -o --no-filename --pcre2 "${CFG[@]}" -r '$1' '\b(?:s3|gs|az|r2|b2)://([a-z0-9][a-z0-9.-]{2,62})' . | sort -u > "$SCAN/backup-buckets.txt"
rg -o -U --no-filename --pcre2 "${X[@]}" -r '$1$2' 'name:\s*["\x27]?(?:AWS_S3|S3|SPACES|GCS|R2|UPLOADS?|MEDIA|FILES?|STORAGE|ASSETS|ATTACHMENTS?)_BUCKET(?:_NAME)?["\x27]?\s*\n\s*value:\s*["\x27]?([a-z0-9][a-z0-9.-]{2,62})|\b(?:AWS_S3|S3|SPACES|GCS|R2|UPLOADS?|MEDIA|FILES?|STORAGE|ASSETS|ATTACHMENTS?)_BUCKET(?:_NAME)?["\x27]?\s*[:=]\s*["\x27]?([a-z0-9][a-z0-9.-]{2,62})' . | sort -u > "$SCAN/app-buckets.txt"
comm -12 "$SCAN/backup-buckets.txt" "$SCAN/app-buckets.txt"          # 8j: any line printed here is an R3 candidate
# 8c. Who can delete or re-policy (R5): policy verbs in IaC, policies, scripts AND runbooks. 8d. Immutability, resource lines only.
echo '# 8c Who can delete or re-policy (R5): policy verbs in IaC, policies, scripts AND runbooks. 8d. Immutability, resou'
rg -n --pcre2 "${X[@]}" '\b(PutBucketPolicy|put-bucket-policy|DeleteBucketPolicy|PutBucketLifecycle(Configuration)?|put-bucket-lifecycle(-configuration)?|setpolicy|setlifecycle|BypassGovernanceRetention)\b|"s3:(\*|Delete\w*|PutBucketPolicy|PutLifecycleConfiguration)"' .
rg -n --pcre2 "${CFG[@]}" '^\s*resource\s+"(aws_backup_vault_lock_configuration|aws_s3_bucket_object_lock_configuration|aws_backup_logically_air_gapped_vault)"|^\s*(object_lock_enabled|is_locked)\s*=\s*true|^\s*(retention_policy|copy_action)\s*\{|^\s*changeable_for_days\s*=|^\s*mode\s*=\s*"(GOVERNANCE|COMPLIANCE)"|ObjectLockEnabled:|immutability_policy|--object-lock-enabled-for-bucket' .

# 9. Declared objectives (prose: runbooks, ADRs, the multi-region block), then every backup schedule.
echo '# 9 Declared objectives (prose: runbooks, ADRs, the multi-region block), then every backup schedule.'
rg -n --pcre2 "${DOC[@]}" '\b(RPO|RTO)\b|[Rr]ecovery (point|time) objective' .
rg -n --pcre2 "${CFG[@]}" '^\s*(schedule|backup_window|preferred_backup_window)\s*[:=]|\bcron\(|^\s*archive_timeout\s*=' .

# 10. Operator and engine backups: Velero PV capture, WAL archiving that lies, CNPG with no stanza, zalando, etcd.
echo '# 10 Operator and engine backups: Velero PV capture, WAL archiving that lies, CNPG with no stanza, zalando, etcd.'
rg -n --pcre2 "${CFG[@]}" '^\s*snapshotVolumes:\s*false|^\s*defaultVolumesToFsBackup:\s*false|^\s*snapshotMoveData:\s*false|^kind:\s*(Schedule|BackupStorageLocation|VolumeSnapshotLocation|ScheduledBackup|ObjectStore)\b' .
rg -n --pcre2 "${CFG[@]}" '^\s*archive_mode\s*=\s*\x27?off|^\s*archive_command\s*=\s*\x27?(/bin/true|true|exit 0|:)\b|archive_command\s*=[^\n]*\|\|\s*(true|exit 0)|^\s*archive_timeout\s*=\s*0\b|archive-async\s*=\s*y' .
# (the FNR == 1 flush runs after FILENAME has moved on, so each Cluster keeps its own file name in fn)
rg -l --pcre2 "${CFG[@]}" '^apiVersion:\s*postgresql\.cnpg\.io/' . | xargs -r awk '
  function f() { if (c && !b) print fn ":" st ": CNPG Cluster with no backup:/plugins: stanza"; c = b = p = 0 }
  FNR == 1 { f() }  /^---/ { f(); next }  /^apiVersion: *postgresql\.cnpg\.io\// { p = 1 }
  /^kind: *Cluster *$/ { if (p) { c = 1; st = FNR; fn = FILENAME } }  /^  (backup|plugins):/ { b = 1 }  END { f() }'
rg -n --pcre2 "${CFG[@]}" 'enableLogicalBackup:\s*false|barmanObjectStore:|etcd-snapshot|etcdctl\s+snapshot\s+save' .

# 11. Drill records: dated restore lines, restore headings, IaC restore testing.
echo '# 11 Drill records: dated restore lines, restore headings, IaC restore testing.'
rg -n --pcre2 "${DOC[@]}" '(?i)\b(restor\w*|rehears\w*|drill\w*)\b[^\n]{0,160}\b20\d\d-\d\d-\d\d\b|\b20\d\d-\d\d-\d\d\b[^\n]{0,160}\b(restor\w*|rehears\w*|drill\w*)\b' .
rg -l --pcre2 "${DOC[@]}" '(?i)^#{1,4}\s.*\b(restore|restores|restoring|rehearsal|drills?|disaster recovery)\b' .
rg -n --pcre2 "${CFG[@]}" '^\s*resource\s+"aws_backup_restore_testing_(plan|selection)"' .

# 12. Destroy reaches the backups (R11) or the key (THR-KMS-WINDOW); backups in the store's own root; any off-host tool (C7).
echo '# 12 Destroy reaches the backups (R11) or the key (THR-KMS-WINDOW); backups in the stores own root; any off-host t'
rg -n --pcre2 "${CFG[@]}" '^\s*(skip_final_snapshot\s*=\s*true|delete_automated_backups\s*=\s*true|force_destroy\s*=\s*true|deletion_protection(_enabled)?\s*=\s*false|prevent_destroy\s*=\s*false|deletion_window_in_days\s*=\s*([7-9]|1\d|2[0-9])\b|PendingWindowInDays:\s*["\x27]?([7-9]|1\d|2[0-9])\b|DeletionPolicy:\s*Delete\b|reclaimPolicy:\s*Delete\b)' .
rg -n --pcre2 -g '*.{ts,js,py,go,java,cs}' "${X[@]}" 'RemovalPolicy\.DESTROY|autoDeleteObjects\s*:\s*true|deletionProtection\s*:\s*false|retainOnDelete\s*:\s*false|\bprotect\s*:\s*false' .
lacks 'aws_db_instance|aws_rds_cluster|aws_docdb_cluster|aws_neptune_cluster' 'deletion_protection *= *true'
rg -l --pcre2 "${TF[@]}" '^\s*resource\s+"aws_(backup_vault|backup_plan|db_snapshot|db_cluster_snapshot|db_snapshot_copy)"' . | xargs -r -n1 dirname | sort -u
rg -l --pcre2 -g 'Dockerfile*' -g '*.{py,rb,go,js,ts}' "${CFG[@]}" '\b(pg_dump(all)?|mysqldump|mongodump|restic|borg(matic)?|kopia|rclone|velero|pgbackrest|wal-g|barman|litestream|gsutil\s+(cp|rsync)|azcopy)\b|\baws\s+s3\s+(cp|sync)\b' .
rg -l --pcre2 -g '*compose*.y*ml' "${X[@]}" '^services:' .
