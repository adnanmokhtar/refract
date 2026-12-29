#!/usr/bin/env bash
# duplication-scan.sh: candidates for copied logic, by class (1 to 3). Read-only; prints groups of <file:line>, never a finding.
# Usage: [BASE=<ref>] [CLONES=fallback] duplication-scan.sh [root]     Exit: 0 ran, 2 bad root, 3 ripgrep missing or built without PCRE2.
# Works with bash 3.2. The page (SKILL.md) says how to read each group.
set -u
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
HERE="$(cd "$(dirname "$0")" && pwd)"
export LC_ALL=C
cd "${1:-.}" 2>/dev/null || { echo "no such folder: ${1:-.}" >&2; exit 2; }
rg --pcre2-version >/dev/null 2>&1 || { echo "NOT-RUN: every group (ripgrep with PCRE2 is not installed). Search by hand with the page's class list."; exit 3; }
W=$(mktemp -d "${TMPDIR:-/tmp}/duplication-scan.XXXXXX") || exit 2
trap 'rm -r "$W"' EXIT
say() { printf '\n== %s\n' "$1"; }
exec 3>&2 2>"$W/err"
echo "duplication-scan: $PWD"
for t in jscpd; do
  [ -x "node_modules/.bin/$t" ] || command -v "$t" >/dev/null 2>&1 || echo "NOT-RUN: $t (not installed): its rules did not look at this tree"
done
echo "files per language (0 = absent, so its groups say nothing):"
D="$W"
BASE="${BASE:-$(git merge-base origin/main HEAD 2>/dev/null)}"   # empty on a whole-repo run with no remote: 3 diff lane is N/A
# jscpd's --ignore is one comma-separated list, so no {a,b} braces: one glob per entry.
IGN='**/node_modules/**,**/vendor/**,**/dist/**,**/build/**,**/.next/**,**/target/**,**/.venv/**,**/*.min.*,**/*.d.ts,**/test/**,**/tests/**,**/__tests__/**,**/spec/**,**/e2e/**,**/__mocks__/**,**/mocks/**,**/fixtures/**,**/testdata/**,**/stories/**,**/migrations/**,**/seeds/**,**/generated/**,**/__generated__/**,**/locales/**,**/i18n/**,**/*.spec.*,**/*.test.*,**/*.test-data.*,**/*.fixture.*,**/*.e2e-spec.*,**/*.stories.*,**/*_test.*,**/test_*.py,**/scripts/**,**/docs/**,**/ai/**,**/*.md,**/*.json,**/*.lock,**/*.yml,**/*.yaml,**/*.sql,**/*.svg,**/*.html'
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/dist/**' -g '!**/build/**' -g '!**/*.d.ts' -g '!**/{test,tests,__tests__,spec,e2e,__mocks__,mocks,fixtures,testdata,stories,migrations,seeds,generated,__generated__,locales,i18n,scripts}/**'
   -g '!**/*.{spec,test,e2e-spec,mock,stories,test-data,fixture,fixtures}.*' -g '!**/{*_test,test_*,conftest}.*' -g '!docs/**' -g '!ai/**')
for t in ts js py go java kotlin cs rust php ruby; do printf '%-7s %s\n' "$t" "$(rg --files -t "$t" "${X[@]}" . | wc -l)"; done   # 0 = lane absent
# 0. Context: a clone tool the project already runs (it owns 3 at its own threshold, which beats jscpd's 50-token default).
say '0 a clone tool the project already runs'
rg --files -g '{.jscpd.json,.jscpd.yml,cpd.xml}' -g '!**/node_modules/**' . ; rg -n --pcre2 '\bjscpd\b|\bpmd\s+cpd\b|\bdupl\b|duplicate-code|\bR0801\b|\bflay\b' -g '{package.json,pyproject.toml,setup.cfg,.pylintrc,pylintrc,.golangci.y*ml,Makefile,*.gradle*,pom.xml,Gemfile}' -g '!**/node_modules/**' .
# 1. Every clone pair, exact and near-miss (--max-gap-lines 3 merges copies that differ by up to 3 lines: kind "similar").
#    --fail-on-empty makes a mis-globbed scan exit 1 instead of printing a clean report. Never add -a: with absolute paths
#    jscpd 5.4 matches --ignore against the whole path, and a checkout under any folder named fixtures/ or build/ scans 0 files.
#    jscpd runs only when already installed (the project's node_modules/.bin, then PATH) — an audit never downloads it.
#    Not installed, CLONES=fallback, or jscpd failed: the shipped token-window finder writes the same report shape
#    (type-1 only: renamed copies are not found). It is a lane, so its line is printed.
CL="$HERE/clones.py"; mkdir -p "$D/all"
say '1 clone pairs (counts; the pairs of 1b follow)'
JSCPD="$( { [ -x node_modules/.bin/jscpd ] && echo node_modules/.bin/jscpd; } || command -v jscpd || true)"
[ -n "$JSCPD" ] || { echo "1 jscpd NOT-RUN (jscpd not installed — to enable: npm i -D jscpd@5)"; CLONES="${CLONES:-not installed}"; }
{ [ -z "${CLONES:-}" ] && "$JSCPD" --max-gap-lines 3 --ignore "$IGN" --fail-on-empty -r json -o "$D/all" --no-colors . > "$D/all.log" 2>&1; } \
  || { echo "1 jscpd ${CLONES:-blocked — $(tail -1 "$D/all.log" 2>/dev/null)} → clones.py"; rg --files -t ts -t js -t py -t go -t java -t kotlin -t cs -t php -t ruby "${X[@]}" . > "$D/files.txt"
       [ -f "$CL" ] && python3 -B "$CL" . "$D/files.txt" "$D/all/jscpd-report.json" || echo "1 blocked — jscpd unavailable and clones.py absent"; }
# 1b. Divergence: a near-miss pair where one copy took a fix commit the other never got. The commit counts when its subject
#     is a fix (conventional type or "fixes #n"), it is newer than the other copy, and it touched <= 30 files (not a sweep).
#     Exact pairs are skipped: copies identical today have not diverged inside the matched range. A one-sided fix wider than
#     30 files is printed WIDE? (a sweep, or the only real fix), never dropped. A copy whose line history starts at the repo's
#     root commit is history-blind: a re-rooted, squashed or shallow history hides every fix made before it.
[ -f "$D/all/jscpd-report.json" ] && python3 -B "$HERE/divergence.py" "$D/all/jscpd-report.json"
# 2. One business rule implemented twice: a domain-verb function defined under the same name in two top-level areas
#    (server and client, two services). Read both bodies.
say '2 one rule name defined in two areas'
V='(?:[a-z]\w*)?(?:[Cc]alc|[Cc]ompute|[Pp]rice|[Pp]ricing|[Rr]ound|[Pp]rorat|[Tt]ax|[Ff]ee|[Cc]ommission|[Dd]iscount|[Tt]otal|[Aa]mount|[Bb]alance|[Rr]efund|[Cc]harge|[Cc]onvert|[Nn]ormali[sz]e|[Vv]alidate|[Ee]ligib|[Ss]ettle|[Pp]ayout|[Qq]uota|[Ll]imit|[Bb]ucket|[Tt]ransition|[Ss]core|[Cc]losed|[Aa]llowed|[Ss]tatusOf|[Cc]ountKey|[Ee]ffective)\w*'
#    Stop-list: a bare verb or noun (`validate`, `settle`, `price`, `round1`, `invalidate`, `statusOf`) is a homonym, not a rule (9 of 16 names on a real monorepo).
rg -n -o --pcre2 '^\s*(?:export\s+)?(?:default\s+)?(?:async\s+)?(?:function\s*\*?\s+|def\s+|func\s+(?:\([^)]*\)\s*)?)\K'"$V"'(?=\s*[(<\[])|^\s*(?:export\s+)?const\s+\K'"$V"'(?=\s*(?::[^=\n]+)?=\s*(?:async\s*)?(?:\([^)\n]*\)|\w+)\s*(?::[^=\n]+)?=>)|^\s+(?:(?:public|private|protected|static|async|override|internal)\s+)*\K'"$V"'(?=\s*\([^)\n]*\)\s*(?::\s*[^{\n]+)?\{\s*$)' -t ts -t js -t py -t go -t java -t kotlin -t cs -t php -t ruby "${X[@]}" . \
 | awk -F: '{ n=split($1,p,"/"); area=p[2]"/"p[3]; k=$3; if (tolower(k) ~ /^(in)?(calc|calculate|compute|price[ds]?|pricing|round[0-9]*|tax|fee|commission|discount|total|amount|balance|refund|charge|convert|normali[sz]e|validate|eligib[a-z]*|settled?|payout|quota|limit|bucket|transition|score|closed|allowed|effective)s?$|^(amount|status|price|total|count)of$/) next; if (!((k,area) in seen)) { seen[k,area]=1; c[k]++; at[k]=at[k]" "$1":"$2 } } END { for (k in c) if (c[k]>1) print c[k], k, at[k] }' | sort -rn
say '2b one rule file name in two areas'
# 2b. A rule copied as a WHOLE FILE escapes grep 2's names: one file stem (`perf-scoring`, `settlement-day.rules` ~ `settlement-day`) in two
#     top-level areas (apps/api vs apps/web, server vs client). Glue files (`x.api.ts`, `x.schema.ts`, `x.controller.ts`) and generic stems are
#     skipped: only a plain stem or a rule-ish suffix pairs. Read both files; agreeing copies are Hardening (they will drift), not findings.
rg --files -t ts -t js -t py -t go -t java -t kotlin -t cs -t php -t ruby "${X[@]}" . | awk -F/ '{ f=$NF; sub(/\.[^.]*$/,"",f); k=split(f,q,"."); g=q[1]; x=(k>1?q[2]:""); area=$2"/"$3
  if (k>2 || (x!="" && x !~ /^(rules?|polic(y|ies)|logic|calc|utils?|helpers?|domain|model|vocab|machine|mappers?|assemblers?|format)$/)) next
  if (tolower(g) ~ /^(mainactivity|mainapplication|appdelegate|gradle|index|main|app|types?|utils?|helpers?|constants?|config|schemas?|errors?|api|client|server|module|routes?|router|registry|hooks?|store|service|controller|models?|mappers?|contracts?|dto|entit(y|ies)|enums?|common|shared|lib|csv|money|logger|http|quer(y|ies)|keys|i18n|setup|env|vocab|phone|format|labels?|columns|fixtures?|mocks?)$/) next
  if (!((g,area) in s)) { s[g,area]=1; c[g]++; at[g]=at[g]" "$0 } } END { for (g in c) if (c[g]>1) print c[g], g, at[g] }' | sort -rn
say '3 clones this change added'
# 3. Diff lane: clones the change added (absent from the merge-base tree), and how many of their ends the diff touched.
#    Exit 1 from --fail-on-new-clones is the signal; "analyzed no files" in the log is a blocked scan.
if [ -n "$BASE" ] && [ -z "$JSCPD" ]; then echo "3 diff lane NOT-RUN (jscpd not installed — to enable: npm i -D jscpd@5)"
elif [ -n "$BASE" ]; then
  "$JSCPD" --ignore "$IGN" --baseline-from-ref "$BASE" --fail-on-new-clones --fail-on-empty -r json -o "$D/new" --no-colors . > "$D/new.log" 2>&1
  rg -q 'analyzed no files' "$D/new.log" && echo "3 blocked — $(tail -1 "$D/new.log")"
  git diff --name-only --diff-filter=AMR "$BASE"...HEAD > "$D/changed.txt"
  [ -f "$D/new/jscpd-report.json" ] && python3 -B "$HERE/new-clones.py" "$D/new/jscpd-report.json" "$D/changed.txt"
else echo "3 diff lane: N/A (no merge-base; whole-repo run)"; fi

say '1 the largest pairs, for reading side by side (first 40)'
[ -f "$D/all/jscpd-report.json" ] && python3 -c 'import json,os,sys
d=json.load(open(sys.argv[1]))["duplicates"]; n=lambda x: x["firstFile"]["end"]-x["firstFile"]["start"]+1; e=lambda y: "%s:%s-%s" % (os.path.normpath(y["name"]),y["start"],y["end"])
for x in sorted(d,key=lambda x:-n(x))[:40]: print(n(x),"lines",x.get("kind"),e(x["firstFile"]),"~",e(x["secondFile"]))' "$D/all/jscpd-report.json"

exec 2>&3
if [ -s "$W/err" ]; then echo; echo "== FAILED searches: these groups are blocked, never clean"; sort -u "$W/err" | head -20; exit 1; fi
exit 0
