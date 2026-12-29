# ai-lib.sh: sourced by the script of each ai-engineering skill, never run alone.
# It gives: the inventory (llm-sites.py) in $RUN/inv, the group printer g, the excludes X and T, and MOD_DIRS (the feature
# folders around every model call). Set RUN to a folder outside the repository to share one inventory between the scripts.
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
NAME="$1"; cd "${2:-.}" 2>/dev/null || { echo "NOT-RUN: no such folder: ${2:-.}"; exit 2; }
command -v rg >/dev/null 2>&1 || { echo 'NOT-RUN (rg not installed): search by hand with the words on the page'; exit 3; }
rg --pcre2-version >/dev/null 2>&1 || { echo 'NOT-RUN (this rg has no PCRE2): search by hand with the words on the page'; exit 3; }
command -v python3 >/dev/null 2>&1 || { echo 'NOT-RUN (python3 not installed): no inventory; read every file that calls a model by hand'; exit 3; }
MAX="${MAX:-60}"; RC=0; G=""; GN=0
RUN="${RUN:-$(mktemp -d "${TMPDIR:-/tmp}/$NAME.XXXXXX")}"; mkdir -p "$RUN/$NAME" 2>/dev/null || { echo 'NOT-RUN (no writable temp folder)'; exit 3; }
OUT="$RUN/$NAME"; exec 3>&1 4>&2
g() {   # close the open group (count, hits, notes), then open the one named
  exec 1>&3 2>&4
  if [ -n "$G" ]; then
    sed 's|^\./||' "$OUT/g$GN" > "$OUT/p$GN"; n=$(grep -c '' "$OUT/p$GN"); echo "== $G: $n"
    if [ "$MAX" -gt 0 ] && [ "$n" -gt "$MAX" ]; then head -n "$MAX" "$OUT/p$GN" | cut -c1-300; echo "   ... $((n - MAX)) more in $OUT/p$GN"
    elif [ "$MAX" -gt 0 ]; then cut -c1-300 "$OUT/p$GN"; else cat "$OUT/p$GN"; fi
    if [ -s "$OUT/e" ] && grep -v 'No files were searched' "$OUT/e" | grep -q .; then echo "   NOT-RUN in part: $(grep -v 'No files were searched' "$OUT/e" | head -n 3 | tr '\n' ' ' | cut -c1-300)"; RC=3; fi
  fi
  G="$1"; GN=$((GN + 1)); if [ -n "$G" ]; then exec 1>"$OUT/g$GN" 2>"$OUT/e"; fi
}
LS="$LIB/llm-sites.py"; INV="$RUN/inv"
if [ ! -s "$INV/evals.tsv" ]; then
  python3 -I -B "$LS" . --out="$INV" --models --evals ${SEAM:+--seam="$SEAM"} > "$OUT/inv.txt" 2>"$OUT/inv.err"; r=$?
  if [ $r -ne 0 ]; then echo "NOT-RUN: the inventory is blocked (llm-sites exit $r): $(head -n 2 "$OUT/inv.err" | tr '\n' ' ')"; exit 3; fi
fi
SITES="$INV/sites.tsv"; MODELS="$INV/models.tsv"; EVALS="$INV/evals.tsv"
grep '^#' "$INV/summary.txt"; echo "# tables: $INV"
# SITES columns: 1 file 2 line 3 kind 4 lane 5 provider 6 api 7 framework 8 model 9 output_cap 10 timeout 11 retries 12 stream
#   13 include_usage 14 tools 15 tool_choice 16 strict 17 stop_read 18 refusal_read 19 usage_read 20 validate 21 loop 22 loop_cap 23 seam 24 eval_ref
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/{dist,build,out,target,coverage,.next,.venv,venv,generated}/**' -g '!**/*.min.*' -g '!*.{md,mdx,lock,snap,map,svg}' -g '!**/docs/**' -g '!/ai/**' -g '!/.claude/**')
TN=(-g '!**/{test,tests,__tests__,spec,specs,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata}/**' -g '!**/*.{spec,test,e2e-spec,stories,test-data}.*' -g '!**/test_*.py' -g '!**/*_test.go' -g '!**/{locales,locale,i18n,translations}/**')
T=("${TN[@]}" -g '!**/{migrations,migration}/**')
MOD_DIRS=(); while IFS= read -r d; do MOD_DIRS+=("$d"); done < <(awk -F'\t' 'NR>1 && ($3=="call" || $3=="client") {print $1}' "$SITES" | while IFS= read -r f; do dirname "$(dirname "$f")"; done | sort -u)
case " ${MOD_DIRS[*]} " in *" . "*) MOD_DIRS=(.) ;; esac   # a call this close to the root widens the search to the repository
[ ${#MOD_DIRS[@]} -gt 0 ] || { echo '# no model call: the groups that read feature folders are N/A'; mkdir -p "$OUT/none"; MOD_DIRS=("$OUT/none"); }
CALLS=(); while IFS= read -r f; do CALLS+=("$f"); done < <(awk -F'\t' 'NR>1 && ($3=="call" || $3=="prompt") {print $1}' "$SITES" | sort -u)
[ ${#CALLS[@]} -gt 0 ] || CALLS=(/dev/null)
site() { awk -F'\t' "NR>1 && $1 {print \$1\":\"\$2\"\\t\"$2}" "$SITES"; }   # site '<awk condition>' '<columns to show>'
r() { rg -n --with-filename --no-heading --pcre2 "$@"; }
