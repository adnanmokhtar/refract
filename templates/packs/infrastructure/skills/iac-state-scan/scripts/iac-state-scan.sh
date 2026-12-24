#!/usr/bin/env bash
# iac-state-scan.sh [root]: backends, locks, secrets in state, pins and state surgery
# Every row is a candidate, never a finding. The number that opens a group is the class (§) in SKILL.md.
# An rg error on stderr means that search did not run: count it NOT-RUN, never zero hits. Reads only. bash 3.2 and later.
SK="$(cd "$(dirname "$0")/../.." && pwd)"   # the folder that holds the sibling skills
[ -n "${SCAN:-}" ] && SCAN="$(cd "$SCAN" && pwd)"
cd "${1:-.}" 2>/dev/null || { echo "NOT-RUN: no such folder: $1" >&2; exit 2; }
command -v rg >/dev/null 2>&1 || { echo "NOT-RUN: ripgrep (rg) is not installed. Nothing was searched: read the files with the questions in SKILL.md."; exit 2; }

SCAN="${SCAN:-$(mktemp -d "${TMPDIR:-/tmp}/iac-state.XXXXXX")}"; LS="${LS:-$SK/iac-lifecycle-scan/scripts}"; ROOTS=(.)
AD='!.{claude,opencode,cursor,windsurf,codex,gemini,kiro,roo,agents}/**'   # installed AI-tool trees (their scripts self-test install lines): never read
X=(-g '!**/node_modules/**' -g '!**/.terraform/**' -g '!**/.terragrunt-cache/**' -g '!**/cdk.out/**' -g '!**/vendor/**' -g '!**/.git/**'
   -g '!**/{test,tests,testdata,__tests__,fixtures,examples,example}/**' -g '!**/*_test.go' -g '!*.{md,mdx,lock,snap}' -g '!**/{docs,locales,i18n,translations}/**' -g '!ai/**' -g "$AD")
TF=(-g '*.tf' -g '*.tofu' -g '*.tf.json' -g '*.hcl')
CI=(-g '*.{yml,yaml,sh,bash,mk}' -g 'Makefile' -g 'Justfile' -g 'Jenkinsfile' -g 'Taskfile*')
RB=(-g '*.{md,sh,bash,mk,yml,yaml}' -g 'Makefile' -g 'Justfile' -g '!**/node_modules/**' -g '!**/.git/**' -g "$AD")   # runbooks ARE read, for install lines
blk(){ rg --files -0 "${TF[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r awk -v K="$1" -v T="$2" -v NEED="$3" -v HAVE="${4:-}" -f "$LS/blocks.awk"; }
# 0. Engines and roots: version files, required_version, root blocks that lack it, directories with .tf and no terraform {} block.
echo '# 0 Engines and roots: version files, required_version, root blocks that lack it, directories with .tf and no terr'
rg --files --hidden -g '.terraform.lock.hcl' -g '.terraform-version' -g '.opentofu-version' -g '.tool-versions' -g 'Pulumi*.y*ml' -g 'cdk.json' -g 'terragrunt.hcl' -g 'atlantis.yaml' "${X[@]}" "${ROOTS[@]}"
rg -n --pcre2 "${TF[@]}" "${X[@]}" '(?:^|\{)\s*required_version\s*=' "${ROOTS[@]}"
blk terraform '' 'required_version'
rg --files -0 -g '*.tf' -g '*.tofu' "${X[@]}" "${ROOTS[@]}" | xargs -0 -r -n1 dirname | sort -u > "$SCAN/tf-dirs.txt"
rg -l --pcre2 -g '*.tf' -g '*.tofu' "${X[@]}" '^terraform\s*\{' "${ROOTS[@]}" | xargs -r -n1 dirname | sort -u | comm -23 "$SCAN/tf-dirs.txt" -
# 1. Backend kind, lock, encryption (1a); committed state (1b); Pulumi backends (1c).
echo '# 1 Backend kind, lock, encryption (1a); committed state (1b); Pulumi backends (1c).'
rg -n --pcre2 "${TF[@]}" "${X[@]}" '(?:^|\{)\s*(backend\s+"[a-z0-9_]+"|cloud\s*\{|remote_state\s*\{|(dynamodb_table|use_lockfile|encrypt|kms_key_id|workspace_key_prefix)\b)|\bencryption\s*\{|\bkey_provider\s+"|\bmethod\s+"(aes_gcm|unencrypted)"' "${ROOTS[@]}"
rg --files --hidden -g '*.tfstate' -g '*.tfstate.backup' -g '!**/.terraform/**' -g '!**/.git/**' -g "$AD" "${ROOTS[@]}"
rg -n --hidden --pcre2 -g 'Pulumi*.y*ml' -g '!**/node_modules/**' -g "$AD" '^\s*backend:\s*$|^\s*url:\s*["\x27]?(s3|gs|azblob|file)://' "${ROOTS[@]}"
rg -n --hidden --pcre2 "${CI[@]}" -g '*.env' "${X[@]}" '\bPULUMI_BACKEND_URL\b|\bpulumi\s+login\b' "${ROOTS[@]}"
# 2. Secret-shaped variables without sensitive (2a); outputs of secret attributes without sensitive (2b); the mechanism (2c).
echo '# 2 Secret-shaped variables without sensitive (2a); outputs of secret attributes without sensitive (2b); the mecha'
blk variable '[^"]*(password|passwd|secret|token|api_?key|private_?key|credential|client_secret)[^"]*' 'sensitive *= *true'
blk output '[^"]+' 'sensitive *= *true' '[.](password|master_password|secret|token|private_key(_pem)?|result|access_key|secret_key)([^a-z_]|$)'
rg -n --pcre2 "${TF[@]}" "${X[@]}" 'resource\s+"(random_password|tls_private_key|random_string)"|\bephemeral\s+"|\b\w+_wo(_version)?\s*=|\bmanage_master_user_password\s*=' "${ROOTS[@]}"
# 3a. Providers with no constraint, dynamic sources, git sources without a SHA, registry modules without version, helm_release without version.
echo '# 3a Providers with no constraint, dynamic sources, git sources without a SHA, registry modules without version, he'
rg -n --pcre2 "${TF[@]}" "${X[@]}" '(?:^|\{)\s*[a-z0-9_-]+\s*=\s*\{\s*source\s*=\s*"[^"]+"\s*\}|^\s*(source|version)\s*=\s*(var|local)\.' "${ROOTS[@]}"
rg -n --pcre2 "${TF[@]}" "${X[@]}" '^\s*source\s*=\s*"(git::|git@|github\.com/|bitbucket\.org/|https?://)[^"]*"' "${ROOTS[@]}" | rg -v --pcre2 '[?&]ref=[0-9a-f]{40}\b'
blk module '[^"]+' 'version *=|source *= *"([.][.]?/|git::|git@|github[.]com/|bitbucket[.]org/|https?://|s3::|gcs::)'
blk resource 'helm_release' 'version *='
# 3b. PIN-HELM: the inventory (joins continuation lines, resolves variables and arrays) and the grep below cross-check each other —
echo '# 3b PIN-HELM: the inventory (joins continuation lines, resolves variables and arrays) and the grep below cross-che'
#     the grep's 14 real-repo lines = 13 UNPINNED + 1 array-passed UNREAD; dedupe by file:line. UNREAD(<var>) is a pin until read (precedents § 63).
[ -f "$SCAN/inventory-platform.tsv" ] && awk -F'\t' 'NR > 1 && $2 == "helm" && ($6 == "UNPINNED" || $6 ~ /^UNREAD/)' "$SCAN/inventory-platform.tsv"
rg -n -U --hidden --pcre2 "${RB[@]}" '^[ \t]*(?:\$[ \t]+|-[ \t]+|run:[ \t]*)?helm[ \t]+(?:upgrade|install)\b(?!(?:[^\n]*\\\n)*[^\n]*--version)' "${ROOTS[@]}"
rg -n --pcre2 -g '*.y*ml' "${X[@]}" '^\s*targetRevision:\s*["\x27]?(HEAD|\*|main|master|[~^]|>=?)|^\s*version:\s*["\x27]?([~^*]|>=?|\d+\.x|\d+\.\d+\.x|\d+\.\*)' "${ROOTS[@]}"
# 3c. Which engine version CI installs.
echo '# 3c Which engine version CI installs.'
rg -n --hidden --pcre2 "${CI[@]}" "${X[@]}" '\b(hashicorp/setup-terraform|opentofu/setup-opentofu|terraform_version|tofu_version|TF_VERSION|TOFU_VERSION)\b' "${ROOTS[@]}"
# 4. Plan and apply in automation: drift jobs, -target/-exclude, saved plans. `-chdir=<dir>` sits between the binary and the subcommand in most CI.
echo '# 4 Plan and apply in automation: drift jobs, -target/-exclude, saved plans. `-chdir=<dir>` sits between the binar'
rg -n --hidden --pcre2 "${CI[@]}" "${X[@]}" '\b(terraform|tofu|terragrunt)\b(?:\s+-chdir=\S+)?\s+(plan|apply|destroy)\b|\s-(target|exclude)(=|\s)|-target-file|-detailed-exitcode|-refresh-only|\bdetect-stack-drift\b|\bpulumi\s+(preview|up|refresh)\b|\bcdk\s+(diff|deploy)\b' "${ROOTS[@]}"
# 5. Workspace branching and backend keys per environment.
echo '# 5 Workspace branching and backend keys per environment.'
rg -n --pcre2 "${TF[@]}" "${X[@]}" '\bterraform\.workspace\b|(?:^|\{)\s*key\s*=\s*"[^"]*\.tfstate"|(?:^|\{)\s*(workspace_key_prefix|prefix)\s*=' "${ROOTS[@]}"
rg -n --hidden --pcre2 "${CI[@]}" "${X[@]}" '(?:^|\s)-backend-config(=|\s)|\b(terraform|tofu)\b(?:\s+-chdir=\S+)?\s+workspace\s+(select|new)\b|\bTF_WORKSPACE\b' "${ROOTS[@]}"
# 6. Default tags and encoded invariants.
echo '# 6 Default tags and encoded invariants.'
rg -n --pcre2 "${TF[@]}" "${X[@]}" '(?:^|\{)\s*(default_tags|precondition|postcondition|validation)\s*\{|^check\s+"' "${ROOTS[@]}"
rg --files -g '*.tftest.hcl' -g '*.tofutest.hcl' -g '!**/node_modules/**' "${ROOTS[@]}"
