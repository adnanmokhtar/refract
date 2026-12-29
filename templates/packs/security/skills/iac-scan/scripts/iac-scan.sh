#!/usr/bin/env bash
# iac-scan: prints candidate lines per group. A hit is a candidate to read, never a finding.
# Usage: bash iac-scan.sh [root]    (default: the current directory)
# The last line lists the groups that ran and found nothing. NOT-RUN = that lane was not searched.
# Windows: jq ends its lines with CRLF there, unless told not to.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || ! type -P jq >/dev/null || if command jq -bn 1 >/dev/null 2>&1; then jq() { command jq -b "$@"; }; else jq() { command jq "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"; }; fi # -b came in 1.7
cd "${1:-.}" || exit 2
command -v rg >/dev/null 2>&1 || { echo "NOT-RUN: every group. ripgrep (rg) is not installed; search by hand from the skill page."; exit 3; }
echo x | command rg -q --pcre2 x 2>/dev/null || { echo "NOT-RUN: every group. This rg has no PCRE2 support; search by hand from the skill page."; exit 3; }
_g=setup
h() { _g="$1"; printf '\n== %s  %s\n' "$1" "$2"; }
rg() { command rg "$@"; local r=$?; [ "$r" -le 1 ] || echo "NOT-RUN: $_g (rg exit $r; its error is above, hits shown are partial)" >&3; return "$r"; }

{ exec 3>&1
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/dist/**' -g '!**/build/**' -g '!**/.terraform/**')
SCAN="$(mktemp -d "${TMPDIR:-/tmp}/iac-scan.XXXXXX")"

# 1. Inventory — which surfaces exist (decides every SKIPPED n/a in the ledger).
h 1a 'inventory: which kinds of file exist'
echo "scratch folder (rendered and extracted files): $SCAN"
rg --files . --hidden "${X[@]}" -g '!.git/**' | rg --pcre2 -i '(^|/)(Dockerfile[^/]*|[^/]+\.dockerfile|(docker-)?compose[^/]*\.ya?ml|[^/]+\.tf|[^/]+\.tfvars|Chart\.yaml|kustomization\.ya?ml|Pulumi[^/]*\.ya?ml|\.gitlab-ci\.yml|[^/]*nginx[^/]*\.conf|Caddyfile|[^/]+\.caddy(file)?|httpd\.conf|apache2?\.conf|\.htaccess|traefik[^/]*\.(ya?ml|toml)|\.env[^/]*|\.dockerignore)$|\.github/workflows/[^/]+\.ya?ml$|(^|/)(conf\.d|sites-(available|enabled))/'
h 1b 'Kubernetes manifests'
rg -l --pcre2 -g '*.y*ml' "${X[@]}" '^kind:\s*(Deployment|StatefulSet|DaemonSet|Pod|Job|CronJob|Service|Ingress|IngressRoute|HTTPRoute|Role|ClusterRole|RoleBinding|ClusterRoleBinding|Secret|NetworkPolicy|ServiceAccount)\b' .
h 1c 'CloudFormation templates'
rg -l -g '*.y*ml' -g '*.json' -g '*.template' "${X[@]}" 'AWSTemplateFormatVersion|Type:\s*"?AWS::' .
h 1d 'proxy config files'
rg -l --pcre2 -g '*.conf' -g '*.nginx' -g '*.conf.template' "${X[@]}" '^\s*(server_name|proxy_pass|listen|location)\s' .
#  e. Edge config embedded in YAML — a ConfigMap key (`Caddyfile: |`, `nginx.conf: |`) or an ingress snippet annotation.
#     Grep 7 globs file names and cannot see it: each block is copied to "$SCAN/edge" with the source's line numbers kept.
E='^\s*-?\s*"?(Caddyfile|[\w.-]+\.(conf|caddy|caddyfile)|nginx\.ingress\.kubernetes\.io/(server|configuration|stream)-snippet)"?\s*:\s*[|>]'
h 1e 'proxy config embedded in YAML, copied to the scratch folder with line numbers kept'
mkdir -p "$SCAN/edge"; rg -l --pcre2 -g '*.y*ml' "${X[@]}" "$E" . | while IFS= read -r f; do awk 'b { if ($0 ~ /^[ \t]*$/) { print ""; next } match($0, /^ */); if (RLENGTH > k) { print substr($0, k + 1); next } b = 0 }
  /^ *(- +)?"?(Caddyfile|[A-Za-z0-9_.-]+\.(conf|caddy|caddyfile)|nginx\.ingress\.kubernetes\.io\/(server|configuration|stream)-snippet)"? *: *[|>]/ { match($0, /^ */); k = RLENGTH; b = 1 }
  { print "" }' "$f" > "$SCAN/edge/$(echo "${f#./}" | sed 's#/#__#g').conf"; echo "$f"; done
#  f. Render every Kustomize dir (Helm: `helm template <chart> -f <values> > "$SCAN/rendered-<chart>.yaml"`); grep 4 reads both.
#     Offline render, never a cluster: an empty kubeconfig first. No kubectl and no kustomize → NOT-RENDERED (§ 3 Unrendered).
export KUBECONFIG="$SCAN/empty-kubeconfig"; : > "$KUBECONFIG"
h 1f 'Kustomize folders rendered to the scratch folder'
rg --files . -g 'kustomization.y*ml' "${X[@]}" | while IFS= read -r k; do d="$(dirname "$k")"; o="$SCAN/rendered-$(echo "${d#./}" | tr '/' '_').yaml"
  if command -v kubectl >/dev/null; then kubectl kustomize "$d" > "$o" && echo "$d"; elif command -v kustomize >/dev/null; then kustomize build "$d" > "$o" && echo "$d"; else echo "NOT-RENDERED $d"; fi; done
#  g. No Terraform / Pulumi / CloudFormation found above → the provisioning commands in runbooks and scripts are the plan § 4 reads.
#     -U: a `create secret` split over `\` lines prints whole (each `--from-literal` key), `kubectl -n ns create` included.
h 1g 'provisioning commands in runbooks and scripts'
rg -n -U --pcre2 -g '*.md' -g '*.sh' "${X[@]}" '^\s*(\$\s+)?(doctl|aws|gcloud|az|gsutil|s3cmd)\s+[\w-]+\s+[\w-]+|kubectl\b[^\n]*?\bcreate\s+secret\b(?:[^\n]*\\\n)*[^\n]*--from-literal' .

# 2. Dockerfile (§ 1) — final-stage user, build secrets, secret files copied in, unverified downloads (pipe or `<(curl …)`),
#    floating bases, then build-time module fetches with no version (`xcaddy --with mod`, `go install …@latest`, `npm i -g x`).
#  a. The final stage's effective USER through the stage chain (`FROM <stage>` inherits it); root:*/0:* are ROOT; a chain
#     that ends at an external base with no USER prints INHERIT-EXTERNAL — read the base's user before rating it.
h 2a 'final Docker stage runs as root, or its user is unknown'
rg --files . -g 'Dockerfile*' -g '*.dockerfile' "${X[@]}" | while IFS= read -r f; do awk 'toupper($1) == "FROM" { n++; r = ""; m = ""; c = 0
    for (i = 2; i <= NF; i++) { if ($i ~ /^--/) continue; if (r == "") { r = $i; continue } if (toupper($i) == "AS" && i < NF) m = tolower($(i + 1)) }
    par[n] = r; ln[n] = FNR; if (m != "") idx[m] = n; next } toupper($1) == "USER" && n { usr[n] = $2; set[n] = 1 } toupper($1) ~ /^(CMD|ENTRYPOINT)$/ { c = FNR }
  END { if (!n) exit; s = n; h = 0; while (!set[s] && (tolower(par[s]) in idx) && h++ < 50) s = idx[tolower(par[s])]; at = FILENAME ":" (c ? c : ln[n]) ": final stage (FROM line " ln[n] ")"
    if (!set[s]) { print at " sets no USER; base " par[s] " -> INHERIT-EXTERNAL (read: crane config " par[s] " | jq -r .config.User)"; exit }
    v = (usr[s] ~ /^(root|0)(:|$)/) ? "ROOT" : (usr[s] ~ /\$/ ? "ARG-DRIVEN (resolve the default)" : "")
    if (v != "") print at " user " usr[s] " -> " v (s != n ? " [inherited from the stage at line " ln[s] "]" : "") }' "$f"; done
h 2b 'secret-named build ARG or ENV'
rg -n --pcre2 -i -g 'Dockerfile*' -g '*.dockerfile' "${X[@]}" '^\s*(ARG|ENV)\s+\w*(SECRET|TOKEN|PASSW(OR)?D|API_?KEY|PRIVATE_?KEY|ACCESS_?KEY|CREDENTIAL)\w*' .
h 2c 'secret files copied into the image'
rg -n --pcre2 -i -g 'Dockerfile*' -g '*.dockerfile' "${X[@]}" '^\s*(COPY|ADD)\s+(--\S+\s+)*[^\n]*(\.env\b|\.pem\b|\.key\b|\.p12\b|\.pfx\b|id_rsa|id_ed25519|\.npmrc|\.pypirc|\.netrc|credentials)' .
h 2d 'ADD from a URL'
rg -n --pcre2 -i -g 'Dockerfile*' -g '*.dockerfile' "${X[@]}" '^\s*ADD\s+(--\S+\s+)*https?://' .
h 2e 'download piped into a shell'
rg -n --pcre2 -i --hidden -g 'Dockerfile*' -g '*.dockerfile' -g '*.sh' -g '*.y*ml' "${X[@]}" '\b(curl|wget)\b[^|\n]*\|\s*(sudo\s+)?(ba|z|da|k)?sh\b|\b((ba|z|da|k)?sh|source|\.)\s+<\(\s*(curl|wget)\b' .
h 2f 'base image with no version'
rg -n --pcre2 -i -g 'Dockerfile*' -g '*.dockerfile' "${X[@]}" '^\s*FROM\s+(--\S+\s+)*[^\s:@]+(:latest)?(\s|$)' .
h 2g 'build tool fetched with no version'
rg -n --pcre2 -g 'Dockerfile*' -g '*.dockerfile' -g '*.sh' "${X[@]}" '(?:--with\s+[^\s@=\\]+(?=\s|$))|\bgo\s+(install|get)\s+\S+@(latest|master|main)\b|\b(npm|pnpm|yarn)\s+(i|install|add)\s+(-g|--global)\s+(@[\w.-]+/)?[\w.-]+(?=\s|$)' .

# 3. Compose (§ 2) — ports without a loopback host IP, literal/default passwords, host-level privilege.
h 3a 'compose ports not bound to loopback'
rg -n --pcre2 -g '*compose*.y*ml' "${X[@]}" '^\s*-\s*[\x22\x27]?(?!127\.0\.0\.1:|localhost:|\[::1\]:)[\d.\[\]:]*\d+:\d+' .
h 3b 'compose literal or default passwords'
rg -n --pcre2 -i -g '*compose*.y*ml' "${X[@]}" '\w*(PASSWORD|_PASS|_PWD)\w*[\x22\x27]?\s*[:=]\s*[\x22\x27]?(?!\$\{)[^\s\x22\x27]+|ALLOW_EMPTY_PASSWORD|HOST_AUTH_METHOD[\x22\x27]?\s*[:=]\s*[\x22\x27]?trust' .
h 3c 'compose host-level privilege'
rg -n --pcre2 -g '*compose*.y*ml' "${X[@]}" '^\s*(privileged:\s*true|network_mode:\s*[\x22\x27]?host|pid:\s*[\x22\x27]?host|ipc:\s*[\x22\x27]?host|cap_add:|userns_mode:\s*[\x22\x27]?host)|(/var)?/run/docker\.sock|seccomp[:=]unconfined|apparmor[:=]unconfined|label[:=]disable' .

# 4. Kubernetes (§ 3) — the source tree AND the rendered output from 1f (a field set only by an overlay exists only there).
K=(-g '*.y*ml' "${X[@]}" -g '!*compose*.y*ml')
h 4a 'pod privilege fields'
rg -n --pcre2 "${K[@]}" '^\s*(privileged:\s*true|allowPrivilegeEscalation:\s*true|runAsNonRoot:\s*false|runAsUser:\s*0\s*$|host(Network|PID|IPC):\s*true|hostPath:|readOnlyRootFilesystem:\s*false|automountServiceAccountToken:\s*true)|\b(SYS_ADMIN|NET_ADMIN|SYS_PTRACE|SYS_MODULE|DAC_READ_SEARCH|BPF)\b|^\s*add:\s*\[?\s*[\x22\x27]?ALL\b' . "$SCAN"
#  b. Per DOCUMENT, not per file: a workload with no runAsNonRoot: true — rendered output plus raw manifests that are not patches.
h 4b 'workloads with no runAsNonRoot: true'
awk 'function f() { if (w && !ok) print fn ":" s ": " w " " n " has no runAsNonRoot: true"; w = n = ""; ok = 0 } FNR == 1 || /^---/ { f() }
  /^kind: *(Deployment|StatefulSet|DaemonSet|Pod|Job|CronJob|ReplicaSet) *$/ { w = $2; fn = FILENAME; s = FNR }
  /^(metadata: *\{ *| +)name: / && w && n == "" { x = $0; sub(/.*name: */, "", x); sub(/[,} ].*/, "", x); n = x }
  /runAsNonRoot: *true/ { ok = 1 } END { f() }' $(ls "$SCAN"/rendered-*.yaml 2>/dev/null) $(rg -l --pcre2 "${K[@]}" -g '!*patch*' '^kind:\s*(Deployment|StatefulSet|DaemonSet|Pod|Job|CronJob)\b' .) /dev/null
h 4c 'literal secret in an env value'
rg -n -U --pcre2 "${K[@]}" -e '-\s*name:\s*[\x22\x27]?\w*(PASSWORD|PASSWD|SECRET|TOKEN|API_?KEY|PRIVATE_?KEY|CREDENTIAL)\w*[\x22\x27]?\s*\n\s*value:\s*\S+' .
h 4d 'committed kind: Secret'
rg -n "${K[@]}" '^kind:\s*Secret\b' .
h 4e 'NetworkPolicy files'
rg -l "${K[@]}" '^kind:\s*NetworkPolicy\b' . || echo "no NetworkPolicy in repo"
h 4f 'LoadBalancer, NodePort, externalIPs'
rg -n --pcre2 "${K[@]}" '^\s*type:\s*[\x22\x27]?(LoadBalancer|NodePort)\b|^\s*externalIPs:' .
h 4g 'dashboard hosts'
rg -n -i --pcre2 "${K[@]}" '^\s*-?\s*host:\s*[\x22\x27]?[\w.-]*(grafana|kibana|prometheus|alertmanager|dashboard|argo|rabbitmq|pgadmin|adminer|phpmyadmin|jaeger|flower|traefik|consul|vault|minio|admin)[\w.-]*' .
h 4h 'edge auth annotations'
rg -n -i "${K[@]}" 'auth-(url|type|signin|secret)|(whitelist|allowlist)-source-range|oauth2-proxy|forwardAuth|basicAuth|router\.middlewares' . || echo "no edge auth annotations in repo"
h 4i 'RBAC wildcards and cluster-admin'
rg -n --pcre2 "${K[@]}" '^\s*-?\s*(verbs|resources|apiGroups):\s*\[[^\]]*[\x22\x27]\*[\x22\x27]|^\s*-\s*[\x22\x27]\*[\x22\x27]\s*$|name:\s*cluster-admin\b' .
#  j. Images deployed by tag, not digest (kustomize newTag too) — read with § 5's who-can-push-that-tag.
h 4j 'images deployed by tag'
rg -n --pcre2 "${K[@]}" '^\s*(-\s*)?image:\s*[\x22\x27]?(?![^\s\x22\x27]*@sha256:)[^\s\x22\x27{]+|^\s*newTag:' .
#  k. NetworkPolicy rules wider than they read: peers with no `ports:` (every port), or `ports:` with no peers (every source).
h 4k 'NetworkPolicy rules wider than they read'
rg -l "${K[@]}" '^kind:\s*NetworkPolicy\b' . "$SCAN" | xargs -r awk 'function f() { if (r && t && !p) print rf ":" r ": " d " rule names peers but no ports"; if (r && p && !t) print rf ":" r ": " d " rule names ports but no peers"; r = 0 }
  FNR == 1 { f(); np = 0; li = -1 }   # flush the previous file: a rule pending at EOF keeps its own file name
  /^---/ { f(); np = 0; li = -1; next } /^kind: *NetworkPolicy/ { np = 1 }
  np && /^ *(ingress|egress): *$/ { f(); match($0, /^ */); li = RLENGTH; ri = -1; d = $1; sub(/:$/, "", d); next }
  np && li >= 0 && /^ *[^ #]/ { match($0, /^ */); n = RLENGTH; if (n < li || (n == li && $0 !~ /^ *- /)) { f(); li = -1; next }
    if ($0 ~ /^ *- /) { if (ri < 0) ri = n; if (n == ri) { f(); r = FNR; rf = FILENAME; p = 0; t = 0; s = substr($0, n + 3) } else s = "" } else s = (n == ri + 2) ? substr($0, n + 1) : ""
    if (s ~ /^(from|to):/) t = 1; if (s ~ /^ports:/) p = 1 } END { f() }'
#  l. Observability backends with auth off (Loki, Prometheus admin API, anonymous Grafana) — chart values included.
h 4l 'observability backends with auth off'
rg -n --pcre2 "${K[@]}" 'auth_enabled:\s*false|--web\.enable-admin-api|enableAdminAPI:\s*true|GF_AUTH_ANONYMOUS_ENABLED\W+true|anonymous:\s*\{?\s*enabled:\s*true|disable_login_form\W+true' .
#  m. Migration and backup jobs — whose DB role and which bucket each one uses (§ 3, § 4).
h 4m 'migration and backup jobs'
rg -n --pcre2 -i "${K[@]}" '^(?!\s*#)[^\n]*?(\bname:\s*[\x22\x27]?([\w-]*migrat[\w-]*[\x22\x27]?\s*$|\w*BACKUP\w*(URI|URL|BUCKET|DEST\w*|TARGET)\b)|\b(migration:(up|run)|db:migrate|migrate\s+(deploy|up)|alembic\s+upgrade|flyway\s+migrate|liquibase\s+update|pg_dump(all)?|mysqldump|mongodump)\b)' .
#  n. NetworkPolicy ipBlock width, with or without `ports:` (4k reads only peers vs ports): a peer CIDR of /20 or wider
#     (IPv6 /64 or wider) — usually the VPC, the node range, a whole RFC 1918 block or the VPN, all of which bypass the edge.
h 4n 'NetworkPolicy ipBlock of /20 or wider'
rg -l "${K[@]}" '^kind:\s*NetworkPolicy\b' . "$SCAN" | xargs -r rg -H -n --pcre2 '^\s*-?\s*cidr:\s*[\x22\x27]?(?:\d{1,3}(?:\.\d{1,3}){3}/(?:[0-9]|1\d|20)|[0-9a-fA-F:]+/(?:[0-9]|[1-5]\d|6[0-4]))[\x22\x27]?\s*(?:#.*)?$'

# 5. Terraform / CloudFormation / bucket policies (§ 4): (a) public data + public DBs, a policy with Principal "*",
#    (b) world-open ingress, (c) Pulumi programs, (d) wildcard IAM, (e) encryption / IMDS / TLS floor, (f) literal passwords.
T=(-g '*.tf' -g '*.tfvars' -g '*.y*ml' -g '*.json' -g '*.template' "${X[@]}" -g '!*compose*' -g '!package*.json')
h 5a 'public data, public databases, Principal *'
rg -n --pcre2 "${T[@]}" '\b(acl\s*=\s*"public-read(-write)?"|AccessControl:\s*PublicRead(Write)?|(block_public_acls|block_public_policy|ignore_public_acls|restrict_public_buckets)\s*=\s*false|"?(allUsers|allAuthenticatedUsers)"?|container_access_type\s*=\s*"(blob|container)"|allow_nested_items_to_be_public\s*=\s*true|publicly_accessible\s*=\s*true|PubliclyAccessible:\s*true)|[\x22\x27]?Principal[\x22\x27]?\s*[:=]\s*(\{\s*[\x22\x27]?AWS[\x22\x27]?\s*[:=]\s*)?\[?\s*[\x22\x27]\*[\x22\x27]' .
h 5b 'ingress open to the world'
rg -n --pcre2 "${T[@]}" '\b(cidr_blocks|ipv6_cidr_blocks|CidrIpv6|CidrIp|source_ranges|source_address_prefix(es)?|cidrBlocks)\b[^\n]*(0\.0\.0\.0/0|::/0|[\x22\x27]\*[\x22\x27]|Internet)' .
h 5c 'Pulumi programs'
rg --files . -g 'Pulumi.y*ml' | xargs -n1 dirname | sort -u | xargs -r -I{} rg -n --pcre2 -g '*.{ts,js,py,go,cs,java,yaml,yml}' -g '!**/node_modules/**' \
  '\b(acl|cannedAcl|publiclyAccessible|publicly_accessible|PubliclyAccessible|httpTokens|http_tokens|HttpTokens|storageEncrypted|storage_encrypted|StorageEncrypted|encrypted)\b\s*[:=]\s*[\x22\x27]?(public-read(-write)?|[Tt]rue|optional|[Ff]alse)\b|\b(cidrBlocks|cidr_blocks|CidrBlocks)\b[^\n]*0\.0\.0\.0/0|[\x22\x27]?\b(Action|Resource)[\x22\x27]?\s*:\s*[\x22\x27]\*[\x22\x27]|\b(allUsers|allAuthenticatedUsers)\b' {}
h 5d 'wildcard IAM'
rg -n --pcre2 "${T[@]}" '[\x22\x27]?\b(Action|actions)[\x22\x27]?\s*[:=]\s*\[?\s*[\x22\x27](\*|[a-z0-9-]+:\*)[\x22\x27]|[\x22\x27]?\bResource[\x22\x27]?\s*[:=]\s*\[?\s*[\x22\x27]\*[\x22\x27]|\bNotAction\b|roles/(owner|editor)\b|role_definition_name\s*=\s*"(Owner|Contributor)"' .
h 5e 'encryption, IMDS and TLS floor'
rg -n --pcre2 "${T[@]}" '\b(http_tokens\s*=\s*"optional"|HttpTokens:\s*optional|(storage_)?encrypted\s*=\s*false|StorageEncrypted:\s*false|enable_https_traffic_only\s*=\s*false|min_tls_version\s*=\s*"TLS1_[01]")' .
h 5f 'literal passwords in Terraform'
rg -n --pcre2 -g '*.tf' -g '*.tfvars' "${X[@]}" '^\s*(password|master_password|admin_password|secret)\s*=\s*"[^"$]+' .
#  g. The registry form of 4j — tags anyone with push can overwrite: ECR `MUTABLE` (also the default when the attribute is
#     absent; the awk lists those), CloudFormation `ImageTagMutability: MUTABLE`, Artifact Registry `immutable_tags = false`.
h 5g 'registries with mutable tags'
rg -n --pcre2 "${T[@]}" 'image_tag_mutability\s*=\s*"MUTABLE(_WITH_EXCLUSION)?"|ImageTagMutability:\s*[\x22\x27]?MUTABLE|immutable_tags\s*=\s*false' .
h 5g2 'ECR repositories with no tag setting'
rg -l -g '*.tf' "${X[@]}" 'resource\s+"aws_ecr_repository"' . | xargs -r awk 'function f() { if (r && !m) print at ": aws_ecr_repository with no image_tag_mutability (the default is MUTABLE)"; r = 0 }
  FNR == 1 || /^resource / { f() } /^resource +"aws_ecr_repository"/ { r = 1; m = 0; at = FILENAME ":" FNR } r && /image_tag_mutability/ { m = 1 } END { f() }'
#  h. Dangling DNS (D1): a declared record whose literal target is a third-party name someone else can claim once it is
#     released. Read whether that bucket, app or site is declared and owned here; CloudFront and ELB targets are not claimable.
h 5h 'DNS records to a third-party name'
rg -n --pcre2 -g '*.zone' "${T[@]}" '\b(records|alias|value|target|cname|content)\b[^\n]*[\x22\x27][\w.-]+\.(s3-website[.-][\w.-]+\.amazonaws\.com|s3\.amazonaws\.com|herokuapp\.com|herokudns\.com|azurewebsites\.net|cloudapp\.(net|azure\.com)|trafficmanager\.net|blob\.core\.windows\.net|azureedge\.net|azurefd\.net|github\.io|elasticbeanstalk\.com|netlify\.app|pages\.dev|vercel\.app|fly\.dev|surge\.sh|ghost\.io|myshopify\.com|readthedocs\.io|bitbucket\.io|wpengine\.com|pantheonsite\.io|web\.app|firebaseapp\.com)\.?[\x22\x27]' .

# 6. CI (§ 5) — the candidate list `ci-security-scan` judges; its pre-flight is the full set on six platforms.
W=(--hidden -g '**/.github/workflows/*.y*ml' -g '**/action.y*ml')
#  a. Privileged and comment triggers (a permission key such as `issues: write` is excluded).
EXT='^(on:\s*\[?[^\n#]*?\b|\s{2}-?\s*)(pull_request_target|workflow_run|issue_comment|pull_request_review_comment|pull_request_review|discussion_comment|discussion|issues)\b(?!\s*:\s*(write|read|none)\b)'
h 6a 'privileged and comment triggers'
rg -n --pcre2 "${W[@]}" "$EXT" .
#  b. Every way PR code reaches the runner, in those files only: head/merge refs, refs/pull/, the head repo, gh pr checkout, git fetch pull/.
h 6b 'pull request code in a privileged workflow'
rg -l --null --pcre2 "${W[@]}" "$EXT" . | xargs -0 -r rg -H -n --pcre2 'ref:\s*[\x22\x27]?\$\{\{\s*github\.(event\.pull_request\.head\.(sha|ref)|head_ref|event\.workflow_run\.head_(sha|branch))|refs/pull/|\bpull/\$\{\{|allow-unsafe-pr-checkout:\s*true|\bgh\s+pr\s+checkout\b|\bgit\s+fetch\b[^\n]*\bpull/|\bmerge_commit_sha\b|repository:\s*[\x22\x27]?\$\{\{\s*github\.event\.(pull_request\.head\.repo|workflow_run\.head_repository)\.full_name'
#  c. Each tainted expression on its own line (-o); integer, enum, boolean and comparison expressions are filtered out.
INJ='\$\{\{(?:(?!\}\}).)*?(?:\bgithub\.event\s*\[|\bgithub\.event\.(?:issue|pull_request|comment|review|review_comment|discussion|discussion_comment|head_commit|commits|pages|workflow_run|inputs|release|merge_group|check_run|check_suite|deployment|client_payload)\b|\bgithub\.head_ref\b|(?<![\w.])inputs\.|(?<![\w.])env\.|\bsteps\.[\w-]+\.outputs\.|\bneeds\.[\w-]+\.outputs\.|(?<![\w.])matrix\.)(?:(?!\}\}).)*\}\}'
h 6c 'outside text in workflow expressions'
rg -n -o --pcre2 "${W[@]}" "$INJ" . | rg -v --pcre2 ':\$\{\{\s*github\.event\.[\w.]+\.(?:number|id|run_number|run_attempt|conclusion|fork|draft|merged)\s*\}\}$|:\$\{\{(?:(?!&&|\|\|)[^}])*(?:==|!=)(?:(?!&&|\|\|)[^}])*\}\}$'
#  d. Non-SHA `uses:`; e. write scopes in every form, flow-map included; f. files with no permissions block; g. secrets in logs; h. self-hosted.
h 6d 'actions not pinned to a commit'
rg -n --pcre2 "${W[@]}" '^\s*-?\s*uses:\s*(?!\./|docker://)[^@\s]+@(?![0-9a-f]{40}\b)\S+' .
h 6e 'write scopes'
rg -n --pcre2 "${W[@]}" 'permissions:\s*write-all|\b(contents|packages|id-token|actions|pull-requests|deployments|security-events|statuses|checks|issues|attestations|pages|discussions|repository-projects)\s*:\s*write\b' .
h 6f 'workflows with no permissions block'
rg --files-without-match "${W[@]}" '^\s*permissions:' .
h 6g 'secrets in logs'
rg -n --pcre2 "${W[@]}" '\b(echo|printf|cat)\b[^\n]*\$\{\{\s*secrets\.|\bset\s+-[a-z]*x|ACTIONS_STEP_DEBUG|\bprintenv\b|toJSON\(\s*secrets\s*\)' .
h 6h 'self-hosted runners'
rg -n --pcre2 "${W[@]}" 'runs-on:\s*\[?[^\n]*\bself-hosted\b' .
#  i. Every actions/checkout without `persist-credentials: false` — the default leaves the token in .git/config for later steps.
h 6i 'checkouts that keep the token'
rg -l "${W[@]}" 'actions/checkout@' . | xargs -r awk 'function f() { if (c && !k) print cf ":" c ": checkout keeps its token in .git/config"; c = 0 } FNR == 1 { f() }
  /^ *[^ #]/ { match($0, /^ */); if (c && (RLENGTH < i || (RLENGTH == i && /^ *- /))) f() } /persist-credentials: *false/ { k = 1 }
  /uses: *actions\/checkout@/ { f(); c = FNR; cf = FILENAME; k = 0; match($0, /^ */); i = /^ *- / ? RLENGTH : RLENGTH - 2 } END { f() }'
#  j. Job containers, service images and `docker://` steps with no digest (a flow-map `container: { image: x }` is a read).
h 6j 'job images with no digest'
rg -n --pcre2 "${W[@]}" '^\s*(container|image)\s*:\s*[\x22\x27]?(?!\$\{\{)(?![^\n]*@sha256:)[\w./-]+(:[\w.-]+)?[\x22\x27]?\s*$|\buses\s*:\s*[\x22\x27]?docker://(?![^\n]*@sha256:)' .
G=(--hidden -g '.gitlab-ci.yml' -g '*.gitlab-ci.yml' -g '**/.gitlab/**/*.y*ml')
h 6k 'GitLab: outside text reaching a shell'
rg -n --pcre2 "${G[@]}" '\b(eval|sh\s+-c|bash\s+-c)\b[^\n]*\$\{?CI_(MERGE_REQUEST_\w+|COMMIT_(MESSAGE|TITLE|DESCRIPTION|BRANCH|REF_NAME|TAG_MESSAGE)|EXTERNAL_PULL_REQUEST_\w+)|\$\{?CI_(MERGE_REQUEST_(TITLE|DESCRIPTION|SOURCE_BRANCH_NAME)|COMMIT_(MESSAGE|TITLE|DESCRIPTION|BRANCH|REF_NAME))\b' .
h 6l 'GitLab: remote includes, floating images, echoed secrets'
rg -n --pcre2 "${G[@]}" '^\s*-?\s*(remote|project):|^\s*image:\s*[\x22\x27]?[^\s:@\x22\x27]+(:latest)?[\x22\x27]?\s*$|\becho\s+[\x22\x27]?\$\{?\w*(TOKEN|SECRET|PASSWORD|KEY)\w*' .

# 7. Edge config (§ 6) — nginx, Caddy, Apache, Traefik; every command also reads the blocks 1e extracted to "$SCAN/edge".
N=(--hidden -g '*.conf' -g '*.nginx' -g '*.conf.template' -g 'Caddyfile*' -g '*.caddy' -g '*.caddyfile' -g '.htaccess' -g 'traefik*.y*ml' -g 'traefik*.toml' -g '*compose*.y*ml' "${X[@]}" -g '!.git/**')
h 7a 'edge config switches'
rg -n --pcre2 "${N[@]}" '^\s*(autoindex\s+on|server_tokens\s+on|ssl_protocols\s[^;]*\b(SSLv[23]|TLSv1(\.1)?)(?![.\d])|ssl_ciphers\s[^;]*(?<![!\w])(RC4|3?DES|MD5|EXPORT|NULL)\b|client_max_body_size\s+0\s*;|add_header\s+Access-Control-Allow-(Origin\s+[\x22\x27]?(\*|\$http_origin)|Credentials\s+[\x22\x27]?true)|file_server\s+browse|Options\s+[^\n]*(?<!-)\bIndexes|ServerTokens\s+(Full|OS)|ServerSignature\s+On|TraceEnable\s+On|SSLProtocol\s+[^\n]*\ball\b(?![^\n]*-TLSv1\b)|admin\s+[\d.]*0\.0\.0\.0:\d+)|--api\.insecure(=true)?|\binsecure:\s*true|exposedByDefault[:=]\s*true' . "$SCAN/edge"
h 7b 'alias path escape'
rg -n -U --pcre2 "${N[@]}" 'location\s+[^\s{]*[^/\s{]\s*\{[^}]*?\balias\s+[^;]*/\s*;' . "$SCAN/edge"
h 7c 'proxy to an internal or admin port'
rg -n --pcre2 "${N[@]}" '^\s*(proxy_pass|reverse_proxy)\s[^\n]*(127\.0\.0\.1|localhost|admin|internal|:(2019|8080|9000|9090|15672|5601|3000)\b)' . "$SCAN/edge"
h 7d 'TLS files with no HSTS'
rg -l --pcre2 "${N[@]}" 'listen\s[^;]*\b443\b|ssl_certificate\s' . "$SCAN/edge" | xargs -r rg --files-without-match 'Strict-Transport-Security'
#  e. Client-IP derivation, edge to app — what every per-IP throttle keys on (CDN → LB → proxy → app, one trusted hop each).
h 7e 'client address and trusted proxies'
rg -n --pcre2 "${X[@]}" -g '!*.md' -g '!**/*.{test,spec}.*' -g '!**/{test,tests,__tests__}/**' 'trusted_proxies|client_ip_headers|real_ip_header|set_real_ip_from|use-forwarded-headers|compute-full-forwarded-for|enable-real-ip|forwarded-for-header|proxy-real-ip-cidr|use-proxy-protocol|\bproxy_protocol\b|externalTrafficPolicy|\btrust[_ ]proxy\b|trustProxy|TRUST_PROXY\w*|ProxyFix|FORWARDED_ALLOW_IPS|forwarded_allow_ips|KnownProxies|ForwardedHeaders|RemoteIpValve|CF-Connecting-IP|True-Client-IP' . "$SCAN/edge"
#  f. Shared state the edge holds a credential for (certificate storage) — compare its host and secret with the app's.
h 7f 'edge storage credentials'
rg -n -A6 --pcre2 "${N[@]}" '^\s*storage\s+(redis|consul|postgres\w*|s3|dynamodb|etcd)\b' . "$SCAN/edge"
#     Then the manifests: a Secret an edge workload (Caddy, nginx, Traefik, Envoy, HAProxy, a gateway) reads that an app workload also reads.
h 7f2 'one Secret read by the edge and the app'
rg -l --sort path --pcre2 "${K[@]}" '^\s*(-\s*)?(secretKeyRef|secretRef)\s*:|^\s*secretName\s*:' . "$SCAN" | xargs -r awk 'function f() { if (w != "") for (s in cur) { if (!index(us[s], " " w " ")) { us[s] = us[s] " " w " "; at[s] = at[s] " " cur[s]; n[s]++ } if (e) ed[s] = ed[s] " " w } split("", cur); w = ""; e = 0; k = 0; p = 0 }
  FNR == 1 || /^---/ { f() } /^kind: *(Deployment|StatefulSet|DaemonSet|Pod|Job|CronJob|ReplicaSet) *$/ { k = 1 }
  k && w == "" && /^  name: / { w = $2; gsub(/[\042\047]/, "", w); if (w ~ /caddy|nginx|traefik|envoy|haproxy|ingress|gateway|edge|proxy/) e = 1 }
  k && /^ +(- +)?image: / && /caddy|nginx|traefik|envoy|haproxy|ingress-controller|gateway/ { e = 1 }
  k && /secretName: / { x = $0; sub(/.*secretName: */, "", x); gsub(/[\042\047 ]/, "", x); cur[x] = FILENAME ":" FNR; next }
  k && /(secretKeyRef|secretRef): *\{/ { x = $0; sub(/.*name: */, "", x); sub(/[,} ].*/, "", x); gsub(/[\042\047]/, "", x); if (x != "") cur[x] = FILENAME ":" FNR; next }
  k && /(secretKeyRef|secretRef): *$/ { p = 1; next } p && /^ +name: / { x = $0; sub(/.*name: */, "", x); gsub(/[\042\047 ]/, "", x); cur[x] = FILENAME ":" FNR; p = 0; next }
  p && !/^ +(key|optional): / { p = 0 }
  END { f(); for (s in ed) if (n[s] > 1) { m = split(substr(at[s], 2), a, " "); for (i = 1; i <= m; i++) print a[i] ": Secret " s " read by edge" ed[s] " and by:" us[s] "-> one credential across trust zones" } }'
#     And by VALUE (runbook-created Secrets, names differ): datastore keys grouped by user across `create secret` blocks;
#     a password-only Redis/Valkey key is the `default` user. Two Secrets on one user → read each mount and the host.
h 7f3 'one datastore user in two runbook Secrets'
rg -l --pcre2 -g '*.md' -g '*.sh' "${X[@]}" 'kubectl\b[^\n]*?\bcreate\s+secret\b' . | xargs -r awk '/kubectl[^#]*create +secret +[a-z-]+ +[^ \\]+/ { s = $0; sub(/.*create +secret +[a-z-]+ +/, "", s); sub(/[ \\`\042\047].*/, "", s); b = 1 }
  b { t = $0; while (match(t, /--from-literal=[A-Za-z0-9_.-]+=(\042[^\042]*\042|\047[^\047]*\047|[^ ]*)/)) { kv = substr(t, RSTART + 15, RLENGTH - 15); t = substr(t, RSTART + RLENGTH)
    k = kv; sub(/=.*/, "", k); v = substr(kv, length(k) + 2); f = ""
    if (k ~ /REDIS|VALKEY|CACHE|QUEUE|MEMCACHE/ || v ~ /rediss?:\/\//) f = "redis"; else if (k ~ /DATABASE|POSTGRES|PG_|MYSQL|MONGO|DSN/ || v ~ /(postgres(ql)?|mysql|mongodb(\+srv)?):\/\//) f = "db"; else if (k ~ /RABBIT|AMQP|NATS|KAFKA|BROKER/ || v ~ /amqps?:\/\//) f = "broker"
    if (f == "") continue; u = "?"
    if (match(v, /:\/\/[^\/@ ]*@/)) { u = substr(v, RSTART + 3, RLENGTH - 4); sub(/:.*/, "", u) } else if (k ~ /PASS(WORD)?/) u = (f == "redis" ? "default" : "?"); else if (v ~ /:\/\//) continue
    r = f " user " u; row[r] = row[r] "\n  " s " " k " " FILENAME ":" FNR; if (!index(sec[r], " " s " ")) { sec[r] = sec[r] " " s " "; n[r]++ } }
    if ($0 !~ /\\[ \t]*$/) b = 0 }
  END { for (r in n) if (n[r] > 1 && r !~ / [?]$/) print r " in " n[r] " Secrets -> one credential across trust zones?" row[r] }'
#  g. Snippet-enabled ingress-nginx: snippet annotations, and the controller flags that allow them (often only in a runbook).
h 7g 'ingress snippet annotations'
rg -n --pcre2 "${X[@]}" -g '!*.md' 'nginx\.ingress\.kubernetes\.io/(server|configuration|stream)-snippet|allow-?[sS]nippet-?[aA]nnotations|annotations-risk-level' .
#  h. A shared cache that can serve one user's response to another (E4): a proxy cache switched on, response headers it is
#     told to ignore, a Caddy / Souin `cache` handler; the nginx files that cache with no `proxy_no_cache` / `proxy_cache_bypass`
#     anywhere; CDN cache behaviours (read which header and cookie the policy keys on).
h 7h 'shared cache switches'
rg -n --pcre2 "${N[@]}" '^\s*proxy_cache\s+(?!off\b)\w+|^\s*proxy_ignore_headers\s[^;]*\b(Set-Cookie|Cache-Control|Vary)\b|^\s*(cache|souin)\s*\{?\s*$' . "$SCAN/edge"
h 7h2 'cached proxies with no bypass'
rg -l --pcre2 "${N[@]}" '^\s*proxy_cache\s+(?!off\b)\w+' . "$SCAN/edge" | xargs -r rg --files-without-match --pcre2 '^\s*proxy_(no_cache|cache_bypass)\s'
h 7h3 'CDN cache policies'
rg -n --pcre2 "${T[@]}" '\b(cache_policy_id|forwarded_values|query_string_cache_keys)\b' .

# 8. Env files that ship (§ 7).
h 8a '.env tracked by git'
git ls-files | rg --pcre2 '(^|/)\.env(\.(?!example$|sample$|template$|dist$|defaults$)[^/]+)?$'
h 8b 'real values in an example env file'
rg -n --hidden --pcre2 -g '.env.example' -g '.env.sample' -g '.env.template' -g '.env.dist' -g '*.env.example' \
  '^\s*\w*(PASSWORD|SECRET|TOKEN|_KEY|DATABASE_URL|DSN|CONNECTION_STRING)\w*\s*=\s*(?![\x22\x27]{0,2}\s*$|[\x22\x27]?(<|your|change|xxx|example|dummy|placeholder|\$\{))\S+' .
h 8c 'COPY . and the .dockerignore entry'
rg -n -i --pcre2 -g 'Dockerfile*' -g '*.dockerfile' "${X[@]}" '^\s*(COPY|ADD)\s+(--\S+\s+)*\.\s' .; rg -n --hidden --pcre2 -g '.dockerignore' "${X[@]}" '^\s*(\*\*/|/)?\.env(\*|\.\*)?\s*$' . || echo "no .dockerignore entry for .env"
} | awk '/^rg [A-Za-z0-9]+ exit [01]$/{next} /^== /{if(t!="")z=z" "id; t=$0; id=$2; next} $0==""&&t!=""{next} {if(t!=""){print "\n" t; t=""} print} END{if(t!="")z=z" "id; print "\nRan, no hits:" (z==""?" none":z)}'
