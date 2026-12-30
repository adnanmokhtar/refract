#!/usr/bin/env bash
# doc-drift-scan.sh [root] : what the docs claim against the code and config (engine doc-claims.py), and the files its env and CLI questions need
# Every row is a candidate, never a finding. A § or number that opens a row is the class in SKILL.md.
# A tool or lane that did not run prints NOT-RUN, BLOCKED or N/A with the reason: that is never a clean result.
# Writes nothing into the root; working files go to a new folder under $TMPDIR. bash 3.2 and later.
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
here="$(cd "$(dirname "$0")" && pwd)"
root="${1:-.}"; cd "$root" 2>/dev/null || { echo "NOT-RUN: no such folder: $root" >&2; exit 2; }
command -v rg >/dev/null 2>&1 || echo "NOT-RUN: ripgrep (rg) is not installed: every search below prints BLOCKED. Read the files with the questions in SKILL.md."

DC="${DC:-$here/doc-claims.py}"; DOCS="${DOCS:-}"
OUT="$(mktemp -d "${TMPDIR:-/tmp}/doc-drift.XXXXXX")"; export GIT_OPTIONAL_LOCKS=0 CI=true DO_NOT_TRACK=1; : > "$OUT/stamp"
ck() { [ "$2" -lt 2 ] || echo "$1 BLOCKED (rg exit $2) — the class is blocked, never 0 hits"; }
python3 -I "$DC" . --lanes=paths,symbols,scripts,flags,versions,tools,env,endpoints,breaking,resources ${DOCS:+--docs="$DOCS"} --out="$OUT/run" > "$OUT/claims.tsv" 2> "$OUT/ledger.txt"
echo "doc-claims exit $? — 0 clean · 1 candidates (not a failure) · 2 BLOCKED: read the ledger's last line"; cat "$OUT/ledger.txt"
cut -f2,3 "$OUT/claims.tsv" | sort | uniq -c | sort -rn                          # status · class
cut -f3,7 "$OUT/claims.tsv" | sort | uniq -c | sort -rn | head -20                 # one root cause = one claim value
X=(-g '!**/node_modules/**' -g '!**/{dist,build,vendor,.venv,target,coverage}/**' -g '!ai/**' -g '!.claude/**' -g '!{CLAUDE,AGENTS}.md' -g '!**/{test,tests,fixtures,testdata}/**')
# D1. The env schema files §8–§10 read: files that read the environment AND build a schema (the refuter reads these).
rg -l0 --pcre2 'process\.env|import\.meta\.env|os\.environ|os\.getenv|BaseSettings' -g '*.{ts,js,mjs,py}' "${X[@]}" . | xargs -0 -r rg -l --pcre2 'z\.object\(|cleanEnv\(|createEnv\(|\(BaseSettings\)|Joi\.object\(|envalid|registerAs\('; ck D1 $?
# D1b. An env schema declared apart from its loader (`env.schema.ts` holds the zod object, `config.loader.ts` reads process.env): named for env, built as a schema.
rg -l --pcre2 '\b\w*[Ee]nv\w*\s*=\s*(?:z\.object|cleanEnv|createEnv|Joi\.object)\(|class\s+\w*(?:Settings|Env)\w*\((?:pydantic_settings\.)?BaseSettings\)' -g '*.{ts,js,mjs,py}' "${X[@]}" .; ck D1b $?
# D2. Docs that run the project's own CLIs: bin and console-script names §4 resolves against their parser.
rg -n --pcre2 '"bin"\s*:|^\[project\.scripts\]|^\[tool\.poetry\.scripts\]|^\[\[bin\]\]' -g 'package.json' -g 'pyproject.toml' -g 'Cargo.toml' "${X[@]}" .; ck D2 $?
# D3. STALE: `Updated:` / `last_reviewed:` stamps in human docs (informational; never counted in BROKEN).
rg -n --no-heading --pcre2 '^(?:Updated|Last updated|Last reviewed|last_reviewed|updated)\s*:\s*\d{4}-\d{2}-\d{2}' -g '*.{md,mdx}' "${X[@]}" . > "$OUT/stamps.txt"; ck D3 $?
python3 -I -c 'import re,sys,datetime as d;t=d.date.today();[print("STALE %s (%d days)"%(l.split(":")[0],(t-d.date.fromisoformat(m.group(1))).days)) for l in open(sys.argv[1]) for m in [re.search(r"(\d{4}-\d{2}-\d{2})",l)] if m and (t-d.date.fromisoformat(m.group(1))).days>30]' "$OUT/stamps.txt"
# D4. Diagram boxes that carry a path (§15): a path that exists neither from the root nor from the doc's folder is a DF-3 candidate, with the commit that removed or renamed it.
echo "§15 diagrams: $(rg -l --pcre2 '^\s*```(?:mermaid|plantuml|dot)|@startuml' -g '*.{md,mdx,puml,dot}' "${X[@]}" . | wc -l | tr -d ' ') files hold one; a box with a name and no path is read by hand"
rg -n --no-heading --pcre2 -o '[\[({]"?(?:[\w@.-]+/)+[\w.@-]*"?[\])}]' -g '*.{md,mdx,puml}' "${X[@]}" . > "$OUT/boxes.txt"; ck D4 $?
sed -E 's/^([^:]+):([0-9]+):[[({]"?([^]")}]+)"?[])}]$/\1 \2 \3/' "$OUT/boxes.txt" | while read -r f n p; do
  awk -v n="$n" 'NR>=n{exit} /^[ \t]*(```|~~~)/{o=!o; l=$0} /@startuml/{o=1;l="plantuml"} /@enduml/{o=0} END{exit !(o && l ~ /mermaid|plantuml|dot/)}' "$f" || continue   # links in prose are DL-1's
  [ -e "${p%/}" ] || [ -e "$(dirname "$f")/${p%/}" ] || echo "§15 DF-3 candidate $f:$n box $p : $(git log -1 --format='%h %s' --diff-filter=RD -- "${p%/}" 2>/dev/null | grep . || echo 'no history')"; done
# Tool lane (§12): spec breaking changes between the last tag and HEAD. oasdiff exits 0 on a breaking diff without --fail-on.
TAG=$(git describe --tags --abbrev=0 2>/dev/null); SPEC=$(rg --files -g '{openapi,swagger}*.{json,yaml,yml}' "${X[@]}" . | head -1)
if [ -z "$TAG" ]; then echo "§12 oasdiff N/A (no release tag)"; elif [ -z "$SPEC" ]; then echo "§12 oasdiff N/A (no committed spec)"
elif ! command -v oasdiff >/dev/null; then echo "§12 oasdiff NOT-RUN (not installed; never npx -y)"
else oasdiff breaking --fail-on ERR "$TAG:${SPEC#./}" "HEAD:${SPEC#./}" > "$OUT/oasdiff.txt"; echo "§12 oasdiff exit $? — 0 none · 1 breaking (each must be in the notes) · other BLOCKED"; fi
find . -newer "$OUT/stamp" -type f -not -path './node_modules/*' -not -path './.git/*' | head -3; echo "write check done (empty = nothing written)"
awk -F'\t' '$2=="MISS"&&($3=="DE-2"||$3=="DH-1"){u++;next} $2=="MISS"{d++} $2=="WRONG"{w++} END{printf "before refuting: Doc drift — DEAD=%d WRONG=%d UNDOCUMENTED=%d STALE=", d, w, u}' "$OUT/claims.tsv"; python3 -I -c 'import re,sys,datetime as d;t=d.date.today();print(sum(1 for l in open(sys.argv[1]) for m in [re.search(r"(\d{4}-\d{2}-\d{2})",l)] if m and (t-d.date.fromisoformat(m.group(1))).days>30))' "$OUT/stamps.txt"
echo "== rows: $OUT/claims.tsv (first 200)"; head -200 "$OUT/claims.tsv"
