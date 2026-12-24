#!/usr/bin/env bash
# iac-lifecycle-scan.sh [root]: identity, replacement, drift and deletion safety in infrastructure code
# Every row is a candidate, never a finding. The number that opens a group is the class (§) in SKILL.md.
# An rg error on stderr means that search did not run: count it NOT-RUN, never zero hits. Reads only. bash 3.2 and later.
SK="$(cd "$(dirname "$0")/../.." && pwd)"   # the folder that holds the sibling skills
[ -n "${SCAN:-}" ] && SCAN="$(cd "$SCAN" && pwd)"
cd "${1:-.}" 2>/dev/null || { echo "NOT-RUN: no such folder: $1" >&2; exit 2; }
command -v rg >/dev/null 2>&1 || { echo "NOT-RUN: ripgrep (rg) is not installed. Nothing was searched: read the files with the questions in SKILL.md."; exit 2; }

SCAN="${SCAN:-$(mktemp -d "${TMPDIR:-/tmp}/iac-life.XXXXXX")}"; LS="${LS:-$SK/iac-lifecycle-scan/scripts}"; ROOTS=(.)
X=(-g '!**/node_modules/**' -g '!**/.terraform/**' -g '!**/.terragrunt-cache/**' -g '!**/cdk.out/**' -g '!**/vendor/**' -g '!**/.git/**'
   -g '!**/{test,tests,testdata,__tests__,fixtures,examples,example}/**' -g '!**/*_test.go' -g '!**/*.{spec,test}.*' -g '!*.{md,mdx,lock,snap}' -g '!**/{docs,locales,i18n,translations}/**' -g '!ai/**')
# NOT excluded: envs/dev, ci-ephemeral/, preview stacks — tagged by environment (precedents § 16, § 18), never dropped.
TF=(-g '*.tf' -g '*.tofu' -g '*.tf.json'); CF=(-g '*.y*ml' -g '*.json' -g '*.template'); CODE=(-g '*.{ts,js,mjs,py,go,java,cs}')
blk(){ rg --files -0 "${TF[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r awk -v K="$1" -v T="$2" -v NEED="$3" -v HAVE="${4:-}" -f "$LS/blocks.awk"; }
# 0. Engines, versions, environment evidence, committed plans.
echo '# 0 Engines, versions, environment evidence, committed plans.'
rg --files -g '*.tf' -g '*.tofu' -g 'Pulumi*.y*ml' -g 'cdk.json' -g 'terragrunt.hcl' -g 'samconfig.toml' -g '*.tfplan' -g '*plan*.json' "${X[@]}" "${ROOTS[@]}"
rg -n --pcre2 "${CF[@]}" "${X[@]}" '^\s*(AWSTemplateFormatVersion|Transform:\s*AWS::Serverless)' "${ROOTS[@]}"
rg -n --pcre2 "${TF[@]}" "${X[@]}" '^\s*required_version\s*=|^\s*(TTL|ttl|Env|env|Environment|environment|Stage|stage)\s*=\s*"|\bterraform\.workspace\b' "${ROOTS[@]}"
# 1. Identity: count over a collection (1a), computed for_each keys (1b), CDK/Pulumi ids built in loops (1c, IaC files only).
echo '# 1 Identity: count over a collection (1a), computed for_each keys (1b), CDK/Pulumi ids built in loops (1c, IaC fi'
rg -n --pcre2 "${TF[@]}" "${X[@]}" '^\s*count\s*=\s*length\(|^\s*count\s*=\s*(var|local)\.[a-z0-9_]+\s*$' "${ROOTS[@]}"
rg -n --pcre2 "${TF[@]}" "${X[@]}" '^\s*for_each\s*=\s*\{\s*for\b|^\s*for_each\s*=\s*toset\(\s*\[' "${ROOTS[@]}"
rg -l --pcre2 "${CODE[@]}" "${X[@]}" '@pulumi/|aws-cdk-lib|\bfrom\s+["\x27]?constructs\b|^\s*import\s+pulumi\b|\baws_cdk\b|\bcdktf\b' "${ROOTS[@]}" > "$SCAN/iac-code.txt"
tr '\n' '\0' < "$SCAN/iac-code.txt" | xargs -0 -r rg -n --pcre2 'new\s+[\w.]+\(\s*(this|scope|self)\s*,\s*`[^`]*\$\{|\.overrideLogicalId\(|\baliases\s*:|new\s+[\w.]+\(\s*`[^`]*\$\{[^`]*`\s*,|\bcdk\s+refactor\b'
# 2. Lifecycle keys, inline or block form (2a); create_before_destroy on a block with no name_prefix (2b).
echo '# 2 Lifecycle keys, inline or block form (2a); create_before_destroy on a block with no name_prefix (2b).'
rg -n --pcre2 "${TF[@]}" "${X[@]}" '(?:^|\{)\s*(ignore_changes\s*=|create_before_destroy\s*=\s*true|replace_triggered_by\s*=|prevent_destroy\s*=\s*(false|var\.|local\.))' "${ROOTS[@]}"
blk resource '[a-z0-9_]+' 'name_prefix' 'create_before_destroy *= *true'
# 3. Refactor blocks and forget semantics.
echo '# 3 Refactor blocks and forget semantics.'
rg -n -U --pcre2 "${TF[@]}" "${X[@]}" '^\s*(moved|removed|import)\s*\{|lifecycle\s*\{[^}]*\b(destroy\s*=\s*(false|var\.|local\.)|enabled\s*=)' "${ROOTS[@]}"
# 5. Imperative escapes (TF, CFN custom resources, CDK AwsCustomResource, Pulumi command).
echo '# 5 Imperative escapes (TF, CFN custom resources, CDK AwsCustomResource, Pulumi command).'
rg -n --pcre2 "${TF[@]}" "${CF[@]}" "${CODE[@]}" "${X[@]}" 'provisioner\s+"(local-exec|remote-exec|file)"|resource\s+"(null_resource|terraform_data)"|data\s+"external"|Type:\s*["\x27]?(Custom::|AWS::CloudFormation::CustomResource)|\bAwsCustomResource\b|\bcommand\.local\.Command\b' "${ROOTS[@]}"
# 6. Perpetual diff.
echo '# 6 Perpetual diff.'
rg -n --pcre2 "${TF[@]}" "${X[@]}" '\b(timestamp|uuid|bcrypt)\(\)|\bplantimestamp\(\)|^\s*most_recent\s*=\s*true' "${ROOTS[@]}"
# 7a. Deletion-safety values set to the unsafe side (inline or block form).
echo '# 7a Deletion-safety values set to the unsafe side (inline or block form).'
rg -n --pcre2 "${TF[@]}" "${X[@]}" '(?:^|\{)\s*(skip_final_snapshot\s*=\s*true|deletion_protection(_enabled)?\s*=\s*false|enable_deletion_protection\s*=\s*false|delete_protection\s*=\s*false|force_destroy\s*=\s*true|force_delete\s*=\s*true|purge_soft_delete_on_destroy\s*=\s*true|delete_automated_backups\s*=\s*true|deletion_window_in_days\s*=\s*([7-9]|1\d|2\d)|final_snapshot\s*=\s*false|retain_on_delete\s*=\s*false)\b' "${ROOTS[@]}"
# 7b. Guards ABSENT per type (unset = provider default; precedents § 59).
echo '# 7b Guards ABSENT per type (unset = provider default; precedents § 59).'
blk resource 'aws_db_instance|aws_rds_cluster|aws_docdb_cluster|aws_neptune_cluster' 'deletion_protection *= *true'
blk resource 'aws_dynamodb_table' 'deletion_protection_enabled *= *true'
blk resource 'aws_lb|aws_alb' 'enable_deletion_protection *= *true'
blk resource 'google_sql_database_instance' 'deletion_protection_enabled *= *true'
blk resource 'aws_elasticache_replication_group' 'final_snapshot_identifier'
blk resource 'hcloud_volume|hcloud_server|hcloud_load_balancer|hcloud_primary_ip|hcloud_floating_ip|hcloud_network' 'delete_protection *= *true'
blk resource 'aws_db_instance|aws_rds_cluster|aws_dynamodb_table|aws_s3_bucket|aws_efs_file_system|aws_kms_key|google_sql_database_instance|google_storage_bucket|azurerm_postgresql_flexible_server|azurerm_mysql_flexible_server|azurerm_storage_account|digitalocean_database_cluster|digitalocean_volume|digitalocean_spaces_bucket|hcloud_volume' 'prevent_destroy *= *true'
# 7c. Module variables whose DEFAULT decides a guard (the precedents § 18 flip).
echo '# 7c Module variables whose DEFAULT decides a guard (the precedents § 18 flip).'
rg -n -U --pcre2 "${TF[@]}" "${X[@]}" 'variable\s+"[^"]*(final_snapshot|deletion_protection|delete_protection|force_destroy|force_delete|prevent_destroy|retention|backup)[^"]*"\s*\{[^}]*\bdefault\s*=\s*(true|false|\d+)' "${ROOTS[@]}"
# 7d. CloudFormation / SAM (and cdk.out after a synth): policies, protection, the stateful types to read.
echo '# 7d CloudFormation / SAM (and cdk.out after a synth): policies, protection, the stateful types to read.'
rg -n --pcre2 "${CF[@]}" "${X[@]}" '^\s*(DeletionPolicy|UpdateReplacePolicy):\s*\S|DeletionProtection(Enabled)?:\s*["\x27]?false|EnableTerminationProtection|^\s*Type:\s*["\x27]?AWS::(RDS::DB(Instance|Cluster)|DynamoDB::(Global)?Table|S3::Bucket|EFS::FileSystem|EC2::Volume|KMS::Key|ElastiCache::ReplicationGroup|DocDB::DBCluster|Neptune::DBCluster|Redshift::Cluster)\b' "${ROOTS[@]}"
# 7e. CDK and Pulumi source.
echo '# 7e CDK and Pulumi source.'
rg -n --pcre2 "${CODE[@]}" "${X[@]}" 'RemovalPolicy\.(DESTROY|SNAPSHOT|RETAIN\w*)|removal_policy\s*=|autoDeleteObjects\s*:\s*true|auto_delete_objects\s*=\s*True|deletionProtection\s*:\s*false|\bprotect\s*:\s*(true|false)|\bretainOnDelete\s*:' "${ROOTS[@]}"
# 7f. Kubernetes volumes (read the RENDER from k8s-render-scan § 0 for what a deployed env really gets).
echo '# 7f Kubernetes volumes (read the RENDER from k8s-render-scan § 0 for what a deployed env really gets).'
rg -n --pcre2 -g '*.y*ml' "${X[@]}" '^\s*(reclaimPolicy|persistentVolumeReclaimPolicy):\s*\S|^kind:\s*(StorageClass|PersistentVolumeClaim|StatefulSet)\b' "${ROOTS[@]}"
