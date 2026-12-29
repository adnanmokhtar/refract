#!/usr/bin/env bash
# egress-trace.sh: the places this skill's page asks you to read. Every line printed is a candidate, not a finding.
# Usage: egress-trace.sh [root]    RUN=<folder outside the repository> keeps the tables · DIRS="a b" searches only those folders
#        FLOW_LOGS=<folder> INVENTORY=<cidr, component, zone; tab separated> run the flow-log part
# Output: "== §<n> <what>" and its lines. Nothing under a header: searched and empty. Exit: 0 all ran, 3 something printed NOT-RUN, 2 bad root.
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
HERE="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; LIB="$HERE/../../unit-cost-probe/scripts"
[ -f "$LIB/cost-lib.sh" ] || { echo 'NOT-RUN (the unit-cost-probe skill is not installed beside this one): search by hand with the words on the page'; exit 3; }
. "$LIB/cost-lib.sh" egress-trace "${1:-.}"
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/{dist,build,out,target,coverage,.next,.turbo,.venv,venv,.terraform}/**'
   -g '!**/{test,tests,__tests__,spec,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata,examples}/**' -g '!**/*.{spec,test,e2e-spec,stories}.*'
   -g '!**/*.test-data.*' -g '!**/{migrations,locales,i18n,translations}/**' -g '!**/{.git,.claude,docs}/**' -g '!**/ai/**' -g '!**/*.md')
CODE=(-g '*.{ts,mts,cts,js,mjs,cjs,py,go,java,kt,rb,php,cs}' "${X[@]}")
CFG=(--hidden -g '*.{tf,tofu,tfvars,yaml,yml,toml,ini,properties,json}' -g '*.env' -g '*.env.*' -g '.env*' "${X[@]}" -g '!**/{package,package-lock,tsconfig,composer,openapi}*.json' -g '!**/*.lock' -g '!**/pnpm-lock.yaml' -g '!**/.github/**')
# 1 EG-1 public base URLs and object hosts (1a: origin host vs CDN host), presigned GETs handed out (1b)
h '1 public URLs and object hosts'; rg -n --pcre2 '\b\w*(PUBLIC|CDN|ASSET|MEDIA|STATIC|FILES?)_?(BASE_)?(URL|HOST|DOMAIN)\b\s*[:=]|\b[\w.-]+\.(digitaloceanspaces\.com|s3[.-][\w.-]*amazonaws\.com|storage\.googleapis\.com|blob\.core\.windows\.net|r2\.(dev|cloudflarestorage\.com)|cloudfront\.net|b-cdn\.net)\b' "${CODE[@]}" "${CFG[@]}" "${ROOTS[@]}"; ck 1a $?
h '1 signed URLs'; rg -n --pcre2 '\bgetSignedUrl\s*\(|\bgenerate_presigned_url\s*\(|\bpresigned(Get|Put)Object\s*\(|\bcreatePresignedPost\b|\bPresignGetObject\b|\bgenerate_signed_url\s*\(|\bgenerateSasUrl\s*\(' "${CODE[@]}" "${ROOTS[@]}"; ck 1b $?
# 2 EG-2 object bytes through the app: the object read (2a) and the response that streams it (2b): the pair in one handler is the read
h '2 object reads'; rg -n --pcre2 '\bnew\s+GetObjectCommand\s*\(|\.get_object\s*\(|\.getObject\s*\(|\bfGetObject\s*\(|\bdownload_(file|fileobj)\s*\(|\.download_as_(bytes|string)\s*\(|\bdownloadToBuffer\s*\(' "${CODE[@]}" "${ROOTS[@]}"; ck 2a $?
h '2 responses that stream'; rg -n --pcre2 '\bnew\s+StreamableFile\s*\(|\b(res|reply|response)\.(pipe|sendFile|download)\s*\(|\.pipe\(\s*(res|reply|response)\b|\.send\(\s*[\w.]*(stream|Stream|Body)\s*\)|\b(StreamingResponse|FileResponse)\s*\(|\bsend_file\s*\(|\bio\.Copy\(\s*w\b|\bc\.(Stream|DataFromReader)\s*\(' "${CODE[@]}" "${ROOTS[@]}"; ck 2b $?
# 3 EG-3 region values per file (3a, distinct values counted): a mismatch is a join across files, never one line
h '3 regions, counted'; rg -o -n --pcre2 '(?i)\b(region|region_name|location|aws_?region|aws_default_region|s3_region|spaces_region|do_region)\b["\x27]?\s*[:=]\s*["\x27]?\K(?!<|\$|\{)[a-z]{2}-[a-z]+-\d\b|(?i)\b(region|location)\b["\x27]?\s*[:=]\s*["\x27]?\K(?!<|\$|\{)(nyc[1-3]|sfo[1-3]|ams[23]|sgp1|lon1|fra1|tor1|blr1|syd1|atl1)\b|\bhttps?://(\w[\w-]*\.)?\K(nyc[1-3]|sfo[1-3]|ams[23]|sgp1|lon1|fra1|tor1|blr1|syd1|atl1)(?=\.(cdn\.)?digitaloceanspaces\.com)|\.s3[.-]\K[a-z]{2}-[a-z]+-\d(?=\.amazonaws\.com)' "${CODE[@]}" "${CFG[@]}" "${ROOTS[@]}" | awk -F: '{print $NF}' | sort | uniq -c | sort -rn; ck 3a ${PIPESTATUS[0]}
# 4 EG-4 public hostnames (4a: ingress hosts, saved) used as a service-to-service target in config or code (4b)
h '4 public hosts'; rg -o --no-filename -N --pcre2 '^\s*-?\s*host:\s*["\x27]?\K[a-z0-9][\w-]*(\.[\w-]+)*\.[a-z]{2,}(?=["\x27]?\s*$)|^\s*-?\s*hosts:\s*\[\s*["\x27]?\K[a-z0-9][\w.-]*\.[a-z]{2,}|\bHost\(`\K[^`]+(?=`\))' -g '*.{yaml,yml,toml}' "${X[@]}" "${ROOTS[@]}" | rg -v --pcre2 '\.(internal|local|svc|cluster\.local|localhost|test|invalid)$|^(localhost|example\.(com|net|org))$' | sort -u | tee "$OUT/hosts.txt"; ck 4a ${PIPESTATUS[0]}
[ -s "$OUT/hosts.txt" ] || echo "__no_public_host__" > "$OUT/hosts.txt"
h '4 public hosts used as a target'; rg -n -F -f "$OUT/hosts.txt" "${CODE[@]}" "${CFG[@]}" -g '!**/{scripts,seeds,web,frontend,client}/**' "${ROOTS[@]}" | rg -i --pcre2 '^[^:]+:\d+:\s*(-\s*)?(value|url|endpoint|base_?url|\w*_(URL|HOST|ENDPOINT)|target)["\x27]?\s*[:=]' | rg -v --pcre2 '^[^:]*(ingress|httproute|gateway|certificate|dns|cors|csp)[^:]*:'; ck 4b ${PIPESTATUS[0]}
# 5 flow logs
h '5 bytes per pair of components'
if [ -n "${FLOW_LOGS:-}" ] && [ -n "${INVENTORY:-}" ]; then need python3 && python3 -I -B "$HERE/flow.py" "$INVENTORY" "$FLOW_LOGS"/* || { echo '   NOT-RUN (flow.py failed on these files)'; RC=3; }; elif [ -n "${FLOW_LOGS:-}" ]; then echo '   NOT-RUN (flow logs given, no INVENTORY): write one from the subnets first'; RC=3; else echo '   no flow logs given (ledger line: NOT-RUN (no flow logs))'; fi
exit $RC
