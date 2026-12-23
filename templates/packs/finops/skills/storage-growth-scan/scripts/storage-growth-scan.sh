#!/usr/bin/env bash
# storage-growth-scan.sh: the places this skill's page asks you to read. Every line printed is a candidate, not a finding.
# Usage: storage-growth-scan.sh [root]    RUN=<folder outside the repository> keeps the tables · DIRS="a b" searches only those folders
# Output: "== §<n> <what>" and its lines. Nothing under a header: searched and empty. Exit: 0 all ran, 3 something printed NOT-RUN, 2 bad root.
HERE="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; LIB="$HERE/../../unit-cost-probe/scripts"
[ -f "$LIB/cost-lib.sh" ] || { echo 'NOT-RUN (the unit-cost-probe skill is not installed beside this one): search by hand with the words on the page'; exit 3; }
. "$LIB/cost-lib.sh" storage-growth-scan "${1:-.}"
XB=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/{dist,build,out,target,coverage,.next,.venv,venv,.terraform}/**'
    -g '!**/{test,tests,__tests__,spec,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata,examples}/**' -g '!**/*.{spec,test,e2e-spec,stories}.*'
    -g '!**/*.test-data.*' -g '!**/{locales,i18n,translations}/**' -g '!**/{.git,.claude}/**' -g '!**/ai/audits/**')
X=("${XB[@]}" -g '!**/migrations/**')            # migrations are read only by 3a (where tables are born)
CODE=(-g '*.{ts,mts,cts,js,mjs,cjs,py,go,java,kt,rb,php,cs}' "${X[@]}")
RULES=(-g '*.{tf,tofu,yaml,yml,json,xml,md,mdx,sh}' "${X[@]}" -g '!**/{package,package-lock,tsconfig,composer}*.json' -g '!**/CHANGELOG.md')
# 1 ST-1 object writes (1a) → the wrapper's prefix or area table (1b, read the code) → lifecycle rules in IaC (1c) and in
#   runbooks, deploy comments or scripts (1e) → delete paths (1d)
h '1 object writes'; rg -n --pcre2 '\bnew\s+(PutObjectCommand|Upload|CreateMultipartUploadCommand|CopyObjectCommand)\s*\(|\.(put_object|upload_file|upload_fileobj|copy_object|fPutObject|uploadData|uploadFile|uploadStream)\s*\(|\.putObject\s*\(|\bbucket\.(file\([^)]*\)\.save|upload)\s*\(|\bblob\.upload_from_(string|filename|file)\s*\(|\bStorage::(disk\([^)]*\)->)?put\w*\(' "${CODE[@]}" "${ROOTS[@]}"; ck 1a $?
h '1 prefixes'; rg -n --pcre2 '\b(prefix|Prefix|area|Area|folder|keyPrefix|key_prefix|s3Area|basePath)\s*[:=]\s*["\x27\x60][\w.${}-]+/["\x27\x60]|\bKey\s*[:=]\s*\x60[\w.-]+/\$\{' "${CODE[@]}" "${ROOTS[@]}"; ck 1b $?
h '1 lifecycle rules in Terraform'; rg -n --pcre2 '^\s*resource\s+"(aws_s3_bucket_lifecycle_configuration|google_storage_bucket|azurerm_storage_management_policy|digitalocean_spaces_bucket)"|^\s*(lifecycle_rule|rule)\s*\{|^\s*(prefix|expiration|days|age|abort_incomplete_multipart_upload_days)\s*[={]' -g '*.{tf,tofu}' "${X[@]}" "${ROOTS[@]}"; ck 1c $?
h '1 lifecycle rules in runbooks and scripts'; rg -n --pcre2 '\b(put|get)-bucket-lifecycle(-configuration)?\b|\bs3cmd\s+(set|get)lifecycle\b|\bmc\s+ilm\b|<LifecycleConfiguration>|"(Expiration|NoncurrentVersionExpiration)"\s*:|(?i:\blifecycle\s+rules?\b)' "${RULES[@]}" "${ROOTS[@]}"; ck 1e $?
h '1 object deletes'; rg -n --pcre2 '\bnew\s+(DeleteObjectCommand|DeleteObjectsCommand)\s*\(|\.(delete_object|delete_objects|deleteObject|deleteObjects|removeObject|removeObjects)\s*\(|\bblob\.delete\s*\(|\bStorage::(disk\([^)]*\)->)?delete\(' "${CODE[@]}" "${ROOTS[@]}"; ck 1d $?
# 2 ST-2 multipart paths and the abort rule on their bucket
h '2 multipart uploads'; rg -n --pcre2 '\bnew\s+Upload\s*\(|\bCreateMultipartUploadCommand\b|\bcreate_multipart_upload\b|\.upload_file(obj)?\s*\(|\bTransferConfig\s*\(|\bmultipart_threshold\b|\bPutObjectStream\b|\bnew\s+TransferManager\b' "${CODE[@]}" "${ROOTS[@]}"; ck 2a $?
h '2 abort rules'; rg -n --pcre2 '\bAbortIncompleteMultipartUpload\b|\babort_incomplete_multipart_upload(_days)?\b|\bDaysAfterInitiation\b' "${RULES[@]}" "${ROOTS[@]}"; ck 2b $?
# 3 ST-3 append-only tables: 3a tables whose name says they only grow (migrations and schema included), 3b retention
#   paths (a delete by age, a partition drop, a TTL index, a retention/purge job)
h '3 tables that only grow, by name'; rg -n -i --pcre2 '\b(create\s+table(\s+if\s+not\s+exists)?|@Entity\(\s*\{?\s*(tableName|name)\s*:|\b__tablename__\s*=|\bdb_table\s*=|\bmodel\s+|\btableName\s*:|\bpgTable\(|\bcreate_table\s*\(?)\s*["\x27\x60]?\w*(event|log|audit|outbox|inbox|idempoten|webhook|deliver|notification|history|activit|job_?run|snapshot|session|attempt|trace|metric)\w*' -g '*.{sql,ts,js,py,rb,prisma,go,java,kt,php,cs}' "${XB[@]}" "${ROOTS[@]}"; ck 3a $?
h '3 deletes by age and retention jobs'; rg -n -i --pcre2 '\bdelete\s+from\s+\S+\s+where\s+[^;]*\b\w*(created|inserted|occurred|received|updated|expire|sent|at|time|ts)\w*\s*<|\b(nativeDelete|deleteMany|delete_many|destroy_all|delete|where)\s*\([^)\n]*(\$lte?\b|__lte?\b|\blte?\(|<\s*[\w(:$])|\bpg_partman\b|\b(drop|detach)\s+partition\b|\bexpireAfterSeconds\b|\bTimeToLiveSpecification\b|^\s*ttl\s*\{|\bclass\s+\w*(Retention|Purge|Prune|Cleanup|Sweep)\w*|\b(sweep|prune|purge)(Expired|Old|Stale)\w*\s*\(' "${CODE[@]}" -g '*.{sql,tf}' "${X[@]}" "${ROOTS[@]}"; ck 3b $?
# 4 ST-4 local growth: file loggers (4a) and their rotation (4b); writer emptyDir and sizeLimit (4c); per-request temp files (4e)
h '4 file loggers'; rg -n --pcre2 '\bnew\s+winston\.transports\.File\b|\bpino\.destination\s*\(|\blogging\.FileHandler\s*\(|\bFileHandler\s*\(|\bcreateWriteStream\s*\([^)]*\.log\b|\blog4j\.appender\.\w+=org\.apache\.log4j\.FileAppender\b|<appender[^>]*FileAppender' "${CODE[@]}" -g '*.{xml,properties,yaml,yml}' "${X[@]}" "${ROOTS[@]}"; ck 4a $?
h '4 rotation'; rg -n --pcre2 '\bRotatingFileHandler\b|\bTimedRotatingFileHandler\b|winston-daily-rotate-file|\bpino-roll\b|\blumberjack\b|RollingFileAppender|\bmaxsize\s*:|\bmaxFiles\s*:|\blogrotate\b' "${CODE[@]}" -g '*.{xml,properties,yaml,yml,conf}' "${X[@]}" "${ROOTS[@]}"; ck 4b $?
h '4 emptyDir and sizeLimit'; rg -n --pcre2 '^\s*emptyDir:\s*(\{\s*\})?\s*$|^\s*sizeLimit:' -g '*.{yaml,yml}' "${X[@]}" "${ROOTS[@]}"; ck 4c $?
h '4 temp files'; rg -n --pcre2 '\bos\.tmpdir\(\)|\bmkdtemp(Sync)?\s*\(|\btempfile\.(mkstemp|mkdtemp|NamedTemporaryFile)\s*\((?![^)]*delete\s*=\s*True)|\bos\.CreateTemp\b|\bFiles\.createTemp(File|Directory)\b' "${CODE[@]}" "${ROOTS[@]}"; ck 4e $?
exit $RC
