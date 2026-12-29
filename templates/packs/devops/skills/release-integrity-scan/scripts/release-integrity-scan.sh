#!/usr/bin/env bash
# release-integrity-scan.sh [root] : release triggers, versions, producers, scans, signatures and what is kept to roll back to
# Every row is a candidate, never a finding. The number that opens a group is the class (§) in SKILL.md.
# A tool or lane that did not run prints NOT-RUN or blocked with the reason: that is never a clean result.
# Reads only; working files go to $SCAN (or a new folder under $TMPDIR). bash 3.2 and later.
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
root="${1:-.}"; cd "$root" 2>/dev/null || { echo "NOT-RUN: no such folder: $root" >&2; exit 2; }
command -v rg >/dev/null 2>&1 || { echo "NOT-RUN: ripgrep (rg) is not installed. Nothing was searched: read the files with the questions in SKILL.md."; exit 2; }

X=(--hidden -g '!.git/**' -g '!**/node_modules/**' -g '!**/{dist,build,out,target,vendor,.venv,venv,__pycache__,coverage,.next,.turbo,generated}/**'
   -g '!**/{test,tests,__tests__,spec,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata,examples}/**' -g '!**/*.{spec,test}.*' -g '!**/{docs,ai,.claude}/**' -g '!*.{md,mdx,snap,lock,svg,map}')
CI=(--hidden -g '.github/workflows/*.{yml,yaml}' -g '**/.gitlab-ci*.yml' -g '.gitlab/**/*.{yml,yaml}' -g '.circleci/*.{yml,yaml}' -g '**/bitbucket-pipelines.yml'
    -g '**/azure-pipelines*.yml' -g '**/Jenkinsfile*' -g '**/action.{yml,yaml}' -g '!**/{node_modules,vendor,test,tests,fixtures,__fixtures__,testdata}/**')
SH=(-g '*.{sh,bash}' -g '**/Makefile' -g '**/Justfile' -g '**/package.json' -g '!**/{node_modules,vendor,test,tests,fixtures,__fixtures__,testdata,docs,.claude,.git}/**')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(#|//)')   # drops comment-only hit lines
PUB='\b(npm|pnpm)\s+publish\b|\byarn\s+npm\s+publish\b|\btwine\s+upload\b|\bcargo\s+publish\b|\bgem\s+push\b|\bdocker\s+push\b|\bbuildx\s+build\b[^\n]*\s--push\b|\bgh\s+release\s+(create|upload)\b|\bgoreleaser\s+release\b|\bchangeset\s+publish\b|\bsemantic-release\b|pypa/gh-action-pypi-publish@|softprops/action-gh-release@|goreleaser/goreleaser-action@'
G=.claude/scripts/ci-graph.py; [ -f "$G" ] || G="$HOME/.claude/templates/repo-baseline/.claude/scripts/ci-graph.py"
SCAN="${SCAN:-$(mktemp -d "${TMPDIR:-/tmp}/release-integrity.XXXXXX")}"; echo "SCAN=$SCAN"
echo '# 0a inventory: CI files, release scripts, release tooling and version files'
rg --files "${CI[@]}" "${SH[@]}" . | rg -v 'package\.json$' | sort
rg --files --hidden . -g '{.release-please-manifest.json,release-please-config.json,.releaserc*,release.config.*,.goreleaser.y*ml,Chart.yaml,lerna.json,CHANGELOG.md}' -g '.changeset/{config,pre}.json' -g '!**/node_modules/**' | sort
echo '# 0b graph (GitHub): which jobs deploy or publish; exit 2 = NOT-RUN, never clean'
: > "$SCAN/graph.txt"; if [ -n "$(rg --files --hidden -g '.github/workflows/*.{yml,yaml}' .)" ]; then python3 "$G" . --deploy-ancestors ${SETTINGS_DIR:+--settings-dir="$SETTINGS_DIR"} > "$SCAN/graph.txt"; echo "ci-graph exit=$?"
  rg 'deploys=yes|publishes=yes|RULESET|NOT-RUN|UNREADABLE' "$SCAN/graph.txt"; else echo 'ci-graph: N/A (no GitHub workflow)'; fi
DJ=" $(rg -o --no-filename --pcre2 '^[^:]+:\d+: JOB job=\S+ deploys=yes' "$SCAN/graph.txt" | sed -E 's/:[0-9]+: JOB job=/:/; s/ deploys=yes//' | tr '\n' ' ')"
echo '# 0c GitHub steps: BUILD / SCAN / PUSH / RELEASE-BOT rows, then one JOB row with its flags'
# The program text is written from inside the working folder: bash keeps a here-document in a folder it can write to, and the root may be read-only.
( cd "$SCAN" && cat > steps.awk <<'AWK'
function ind(s) { match(s, /^[ \t]*/); return RLENGTH }
function val(s) { sub(/^[^:]*:[ \t]*/, "", s); gsub(/[\x27"]/, "", s); return s }
function row(k, n, rest) { printf "%s:%d: %s job=%s %s\n", FILENAME, n, k, job, rest }
function build(n, p, l, via) { row("BUILD", n, "via=" via " publish=" p " load=" l); nb++; if (p != "no") { np++; if (ns) late = 1 } else if (l == "yes") nl++ }
function scan(n, r, via) { row("SCAN", n, "via=" via " ref=" r); ns++; if (r == "tag") stag = 1 }
function step() { if (sl == 0) return
  if (su ~ /^docker\/build-push-action@/) { p = (sp ~ /^true/) ? "yes" : (sp ~ /^\$\{\{/) ? "expr" : "no"; if (p == "no" && so ~ /push=true/) { p = "outputs"; viaout = 1 }
    build(sl, p, (sld ~ /^true/ || so ~ /type=docker/) ? "yes" : "no", "build-push") }
  if (su ~ /^(aquasecurity\/trivy-action|anchore\/scan-action|docker\/scout-action)@/) scan(sl, (sr ~ /@sha256|digest/) ? "digest" : "tag", su)
  if (su ~ /(release-please-action|^changesets\/action|semantic-release-action)@/) row("RELEASE-BOT", sl, "uses=" su " token=" ((stok == "") ? "default(GITHUB_TOKEN)" : (stok ~ /GITHUB_TOKEN|github\.token/) ? "GITHUB_TOKEN" : "other"))
  sl = 0; su = sp = sld = so = sr = stok = "" }
function jobend() { step(); fn = FILENAME; sub(/^\.\//, "", fn); dep = index(DJ, " " fn ":" job " ") > 0
  if (job != "" && (nb || ns)) printf "%s:%d: JOB job=%s builds=%d publishes=%d loads=%d scans=%d digest-ref=%s%s%s%s%s%s\n", FILENAME, jl, job, nb, np, nl, ns, (dg ? "yes" : "no"),
    (late ? " REBUILD-AFTER-SCAN" : ""), (viaout ? " PUSH-VIA-OUTPUTS" : ""), (stag && np ? " SCAN-BY-TAG" : ""), (dep && nb ? " BUILD-IN-DEPLOY" : ""), (np && !dg ? " NO-DIGEST-HANDOFF" : "")
  nb = np = nl = ns = dg = late = viaout = stag = 0; si = -1 }
/^jobs:/ { injobs = 1; next }
injobs && /^  [A-Za-z0-9_-]+:[ \t]*$/ { jobend(); job = $1; sub(/:$/, "", job); jl = FNR; next }
job == "" || /^[ \t]*#/ { next }
/outputs\.digest|@sha256:|imagetools[ \t]+create|crane[ \t]+(copy|digest)/ { dg = 1 }
/^[ \t]*-[ \t]/ { i = ind($0); if (si < 0 || i == si) { si = i; step(); sl = FNR } }
sl && /uses:[ \t]*/ { s = $0; sub(/.*uses:[ \t]*/, "", s); sub(/[ \t].*/, "", s); su = s }
sl && /^[ \t]+push:/ { sp = val($0) }
sl && /^[ \t]+load:/ { sld = val($0) }
sl && /^[ \t]+outputs:/ { so = val($0) }
sl && /^[ \t]+image-ref:/ { sr = val($0) }
sl && /^[ \t]+token:/ { stok = val($0) }
/docker[ \t]+(buildx[ \t]+)?build[ \t]/ { p = ($0 ~ /--push/) ? "yes" : "no"; build(FNR, p, (p == "yes") ? "no" : "yes", "run") }
/(npm|pnpm|yarn)[ \t]+(run[ \t]+)?build\b|go[ \t]+build[ \t]|mvn[ \t]+(package|install)|gradlew?[ \t]+(build|assemble)/ { row("BUILD", FNR, "via=run kind=app"); nb++ }
/docker[ \t]+push[ \t]/ { row("PUSH", FNR, "via=run"); np++; if (ns) late = 1 }
/trivy([:@][^ \t]*)?[ \t].*image|grype([:@][^ \t]*)?[ \t]|docker[ \t]+scout[ \t]+cves/ { t = $0; sub(/.*(trivy|grype)([:@][^ \t]*)?[ \t]|.*scout[ \t]+cves/, "", t); scan(FNR, (t ~ /@sha256|digest|DIGEST/) ? "digest" : "tag", "run") }   # a docker-run scanner's own @sha256 pin is not the scanned ref
END { jobend() }
AWK
) || echo "NOT-RUN: could not write steps.awk into $SCAN: its rows below are missing, not clean"
rg --files --hidden -g '.github/workflows/*.{yml,yaml}' . | sort | while IFS= read -r f; do awk -v DJ="$DJ" -f "$SCAN/steps.awk" "$f"; done | tee "$SCAN/steps.txt"
echo '# 0d logical lines of every CI file and release script, `\` continuations joined: greps 3-5 read this, so a command split over lines is one hit'
rg --files "${CI[@]}" "${SH[@]}" . | sort | while IFS= read -r f; do awk -v F="$f" '{ l = $0; if (b == "") s = FNR; if (l ~ /\\[ \t]*$/) { sub(/\\[ \t]*$/, "", l); b = b l " "; next } print F ":" s ":" b l; b = "" }' "$f"; done > "$SCAN/lines.txt"
L() { rg -N --no-filename --pcre2 "$@" "$SCAN/lines.txt" | "${NC[@]}"; }
wc -l < "$SCAN/lines.txt" | sed 's/^ */logical lines: /'
echo '# 1a release triggers (tag push, release published, GitLab tag pipelines, Jenkins tag stages); 1b files with no ancestry check'
rg -n --sort path --pcre2 "${CI[@]}" '^\s{4}tags\s*:|^\s{2}release\s*:|^on\s*:[^\n#]*\brelease\b|^\s*types\s*:\s*\[?\s*(published|released)\b|\bif\s*:\s*[\x27"]?\$CI_COMMIT_TAG\b|^\s*-\s*tags\s*$|\bbuildingTag\s*\(|\bwhen\s*\{\s*tag\b' . | "${NC[@]}" | tee "$SCAN/triggers.txt"
cut -d: -f1 "$SCAN/triggers.txt" | sort -u | while IFS= read -r f; do rg -q --pcre2 'merge-base\s+--is-ancestor|branch\s+(-r\s+)?--contains|\bgithub\.event\.base_ref\b|\$CI_COMMIT_REF_PROTECTED\b' "$f" || echo "$f: NO-ANCESTRY-CHECK"; done
echo '# 2 version sources: manifests, chart, release-please manifest, changesets pre mode, ldflags / VERSION build args, changelog head'
rg -n --sort path --pcre2 -g '**/package.json' -g '**/pyproject.toml' -g '**/Cargo.toml' -g '**/Chart.yaml' -g '**/pubspec.yaml' "${X[@]}" '^\s{0,2}"version"\s*:\s*"[^"]+"|^\s*version\s*=\s*"[^"]+"|^(version|appVersion)\s*:\s*\S+' . | rg -v '"0\.0\.0"'
rg -n --sort path --hidden -g '.release-please-manifest.json' -g '.changeset/pre.json' -g '!**/node_modules/**' '"[^"]+"\s*:\s*"[^"]+"' .
L -e '-ldflags[^\n]*-X[^\n]*[Vv]ersion=|--build-arg\s+\w*VERSION\w*='
rg --files . -g 'CHANGELOG.md' -g '!**/node_modules/**' | while IFS= read -r f; do rg -n -m1 --pcre2 '^#{1,3}\s*\[?v?\d+\.\d+\.\d+' "$f" | sed "s|^|$f:|"; done
echo '# 3a publish sites (with 0c BUILD publish!=no: every producer); 3b files that publish with no existence guard; 3c pushes to a version tag'
L "$PUB" | tee "$SCAN/publish.txt"
{ cut -d: -f1 "$SCAN/publish.txt"; rg 'BUILD .*publish=(yes|expr|outputs)|PUSH ' "$SCAN/steps.txt" | cut -d: -f1; } | sort -u | while IFS= read -r f; do
  rg -q --pcre2 '\bnpm\s+view\b[^\n]*version|--skip-existing\b|skip-existing\s*:\s*true|--skip-duplicate\b|\bkeep-existing\b|\bimagetools\s+inspect\b|\bcrane\s+(digest|manifest)\b|\bmanifest\s+inspect\b|\bgh\s+release\s+view\b|\bchangeset\s+publish\b' "$f" || echo "$f: NO-EXISTENCE-GUARD"; done
L '\bdocker\s+push\s+\S+:["\x27]?(\$\{?\{?\s*(env\.)?\w*(VERSION|TAG|ref_name|COMMIT_TAG)\w*|v?\d+\.\d+)|\bbuildx\s+build\b[^\n]*\s-t\s+\S+:["\x27]?\$\{?\w*(VERSION|TAG)\w*[^\n]*--push'
echo '# 4a per-environment build inputs; 4b digest hand-off vs deploy by tag; 4c scans outside GitHub steps (by tag or by digest)'
L -e '--build-arg\s+\w*(ENV|STAGE|PROFILE)\w*=|--build-arg\s+(NEXT_PUBLIC|VITE|REACT_APP|EXPO_PUBLIC)_\w+=|^[^:]+:\d+:\s+(NEXT_PUBLIC|VITE|REACT_APP|EXPO_PUBLIC)_\w+='
rg -n --sort path --pcre2 -g '**/Dockerfile*' -g '**/*.dockerfile' -g '**/Containerfile*' "${X[@]}" '^\s*ARG\s+\w*(ENV|STAGE|PROFILE)\b|^\s*COPY\s+\S*\.env\.(prod|production|staging)\b' .
echo "digest hand-off lines: $(L 'outputs\.digest\b|@sha256:|\bcrane\s+(copy|digest)\b|\bskopeo\s+copy\b|\boras\s+cp\b|\bimagetools\s+create\b' | wc -l | tr -d ' ') · kustomize digest: $(rg -c --pcre2 -g '**/kustomization.{yml,yaml}' "${X[@]}" '^\s+digest\s*:' . | wc -l | tr -d ' ') files · newTag (deploy by tag, security iac-scan 4j): $(rg -n --pcre2 -g '**/kustomization.{yml,yaml}' "${X[@]}" '^\s+newTag\s*:' . | wc -l | tr -d ' ')"
L '\btrivy\b[^\n]*\bimage\b|\bgrype\s|\bdocker\s+scout\s+cves\b' | rg -v '^\./\.github/workflows/' | awk '{ t = $0; sub(/.*(trivy|grype)([:@][^ \t]*)?[ \t]|.*scout[ \t]+cves/, "", t); print $0 ((t ~ /@sha256|[Dd][Ii][Gg][Ee][Ss][Tt]/) ? "  ref=digest" : "  ref=TAG") }'
echo '# 5a verify / sign / attest / attach, classified; 5b scanner and signer floors and pins (THR-SCANNER-FLOOR); 5c SBOM and provenance producers; 5d release assets with no checksum; 5e secret build args (routed)'
L '\bcosign\s+(verify|sign|attest|attach)\b|\bgh\s+attestation\s+verify\b|\bslsa-verifier\b' | awk '{ b = $0; split(b, h, ":"); at = h[1] ":" h[2] ":"
  if (b ~ /cosign[ \t]+verify/) { id = (b ~ /--certificate-identity-regexp/) ? "REGEXP" : (b ~ /--certificate-identity[ =]/) ? "exact" : (b ~ /--key[ =]/) ? "key" : "NONE"
    printf "%s VERIFY tool=cosign identity=%s issuer=%s tlog=%s ref=%s%s\n", at, id, (b ~ /--certificate-oidc-issuer[ =]/ ? "yes" : (id == "key" ? "n/a" : "NO")), (b ~ /insecure-ignore-(tlog|sct)/ ? "IGNORED" : "ok"), (b ~ /@sha256|@\$|[Dd][Ii][Gg][Ee][Ss][Tt]/ ? "digest" : "TAG"), (b ~ /\|\|[ \t]*(true|:)/ ? " MASKED" : "") }
  else if (b ~ /gh[ \t]+attestation[ \t]+verify/) printf "%s VERIFY tool=gh-attestation signer=%s source-ref=%s scope=%s\n", at, (b ~ /--signer-(workflow|repo|digest)|--cert-identity[ =]/ ? "yes" : "NO"), (b ~ /--source-ref/ ? "yes" : "NO"), (b ~ /--repo[ =]|[ \t]-R[ \t]/ ? "repo" : (b ~ /--owner/ ? "OWNER-ONLY" : "?"))
  else if (b ~ /cosign[ \t]+sign[ \t]/) printf "%s SIGN recursive=%s ref=%s\n", at, (b ~ /--recursive/ ? "yes" : "no"), (b ~ /@sha256|@\$|[Dd][Ii][Gg][Ee][Ss][Tt]/ ? "digest" : "TAG")
  else if (b ~ /cosign[ \t]+attest[ \t]/) printf "%s ATTEST type=%s\n", at, (b ~ /--type[ =]slsaprovenance1/ ? "slsaprovenance1" : b ~ /--type[ =]slsaprovenance/ ? "slsaprovenance(v0.2)" : b ~ /--type[ =](cyclonedx|spdx)/ ? "sbom" : "other")
  else if (b ~ /cosign[ \t]+attach/) printf "%s ATTACH (an unsigned blob; deprecated, removed in cosign v4)\n", at
  else print b }'
L 'cosign-release\s*:\s*\S+|\bCOSIGN_VERSION\s*[:=]\s*\S+|sigstore/cosign:v?[\d.]+|\b(aquasec/trivy|anchore/syft|anchore/grype|hadolint/hadolint|rhysd/actionlint)\b[^\s"\x27)]*|aquasecurity/(trivy-action|setup-trivy)@\S+|\bzizmor@\S+' | awk '
  function below(v, f,   a, b, i) { split(v, a, "."); split(f, b, "."); for (i = 1; i <= 3; i++) { if (a[i] + 0 < b[i] + 0) return 1; if (a[i] + 0 > b[i] + 0) return 0 } return 0 }
  function ver(re,   v) { if (!match($0, re)) return ""; v = substr($0, RSTART, RLENGTH); sub(/^[^0-9]*/, "", v); return v }
  { t = ""
    if ($0 ~ /cosign-release|COSIGN_VERSION|sigstore\/cosign:/) { t = "cosign"; f = "3.1.3"; v = ver("(release|VERSION|cosign:)[^0-9]*[0-9]+[.][0-9]+[.][0-9]+") }
    else if ($0 ~ /zizmor@/) { t = "zizmor"; f = "1.28.0"; v = ver("zizmor@v?[0-9]+[.][0-9]+[.][0-9]+") }
    else if ($0 ~ /rhysd\/actionlint/) { t = "actionlint"; f = "1.7.12"; v = ver("actionlint[:/@]v?[0-9]+[.][0-9]+[.][0-9]+") }
    if (t != "") { print $0 "  " t "=" (v == "" ? "?" : v) ((v != "" && below(v, f)) ? "  BELOW-FLOOR(" f ")" : ""); next }
    if ($0 ~ /(aquasec\/trivy|anchore\/(syft|grype)|hadolint\/hadolint):/ && $0 !~ /@sha256:/) { print $0 "  NO-DIGEST-PIN"; next }
    print }'
L '^[^:]+:\d+:\s+sbom\s*:\s*\w+|--sbom[= ]\w+|\bsyft\b|^[^:]+:\d+:\s+provenance\s*:\s*\S+|--provenance[= ]\S+|actions/attest(-build-provenance|-sbom)?@|slsa-github-generator|^[^:]+:\d+:\s+attestations\s*:\s*false'
cut -d: -f1 "$SCAN/publish.txt" | sort -u | while IFS= read -r f; do rg -q --pcre2 '\bgh\s+release\s+(create|upload)\b|softprops/action-gh-release@|\bgoreleaser\b' "$f" && ! rg -q --pcre2 '\bsha256sum\b|\bshasum\b|SHA256SUMS|checksums?\.txt|^\s*checksum\s*:|actions/attest' "$f" && echo "$f: ASSETS-NO-CHECKSUM"; done
rg -n --sort path -U --pcre2 "${CI[@]}" 'build-args\s*:[^\n]*\n(?:[ \t]{8,}[^\n]*\n){0,8}?[ \t]{8,}[^\n]*\$\{\{\s*secrets\.' . | rg ':\s*build-args' | sed 's/$/  SECRET-BUILD-ARG (routed: security iac-scan 2b)/'
echo '# 6 release automation outside GitHub (GitHub rows are RELEASE-BOT in 0c)'
L '\bsemantic-release\b|\brelease-please\b|\bchangeset\s+version\b' | rg -v '^\./\.github/workflows/'
echo '# 7a retention that can delete N-1 (registry lifecycle, package cleanup, Helm history, artifact retention); 7b rollback units: what they redeploy'
rg -n --sort path --pcre2 -g '*.{json,tf,yml,yaml}' "${CI[@]}" "${SH[@]}" "${X[@]}" -g '!**/package.json' '"countNumber"\s*:\s*[1-3]\b|\bcount_number\s*=\s*[1-3]\b|countMoreThan"?\s*:\s*[1-3]\b|\bmin-versions-to-keep\s*:\s*[0-3]\b|\bdelete-only-untagged-versions\s*:\s*true|\bdelete-untagged\b|--history-max[ =][01]\b|\bretention-days\s*:\s*1\b|\bkeep[-_]last\s*[:=]\s*[1-3]\b' . | "${NC[@]}"
L '\brollout\s+undo\b|\bhelm\s+rollback\b|\bargocd\s+app\s+rollback\b|\bset\s+image\b[^\n]*(PREV|[Pp]revious|ROLLBACK)|^[^:]+:\d+:\s*-?-(to|rollback|previous)\)' | rg -v --pcre2 '\b(die|echo|printf|say|warn|fail)\s+["\x27]'
rg --files "${CI[@]}" "${SH[@]}" . | rg -i 'rollback' | sed 's/$/: ROLLBACK-UNIT (read what it redeploys)/'
