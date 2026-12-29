# data-lib.sh: sourced by the script of each data-engineering skill, never run alone.
# It gives: the root check, $OUT (outside the repository), the group header h, the search check ck, and graph (the dbt reader).
# Set RUN to a folder outside the repository to keep the tables; set DIRS="analytics dags" to search only those folders of the root.
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
NAME="$1"; cd "${2:-.}" 2>/dev/null || { echo "NOT-RUN: no such folder: ${2:-.}"; exit 2; }
command -v rg >/dev/null 2>&1 || { echo 'NOT-RUN (rg not installed): search by hand with the words on the page'; exit 3; }
rg --pcre2-version >/dev/null 2>&1 || { echo 'NOT-RUN (this rg has no PCRE2): search by hand with the words on the page'; exit 3; }
RUN="${RUN:-$(mktemp -d "${TMPDIR:-/tmp}/$NAME.XXXXXX")}"; OUT="$RUN/$NAME"
mkdir -p "$OUT/none" 2>/dev/null || { echo 'NOT-RUN (no writable temp folder)'; exit 3; }
ROOTS=(.); if [ -n "${DIRS:-}" ]; then ROOTS=($DIRS); fi
RC=0
h() { printf '== §%s\n' "$1"; }
ck() { [ "$2" -lt 2 ] || { echo "   NOT-RUN in part: $1 (rg exit $2)"; RC=3; }; }
graph() {   # graph <classes> <summary lines>: the dbt project read without dbt; tables in $OUT/graph
  h 'G the dbt project: models, tests, sources and what they lack (model-graph.py)'
  command -v python3 >/dev/null 2>&1 || { echo '   NOT-RUN (python3 not installed): read every model, its YAML and dbt_project.yml by hand'; RC=3; return; }
  python3 -I -B "$LIB/model-graph.py" "${ROOTS[@]}" --out="$OUT/graph" --class="$1" > "$OUT/graph.txt" 2> "$OUT/graph.err"; r=$?
  case $r in
    0) sed -n "2,$2p" "$OUT/graph.txt"; grep '^\[' "$OUT/graph.txt"; echo "   tables: $OUT/graph" ;;
    4) echo '   no dbt project' ;;
    *) echo "   NOT-RUN: $(head -n 2 "$OUT/graph.err" | tr '\n' ' ')"; RC=3 ;;
  esac
}
py() { command -v python3 >/dev/null 2>&1 || { echo '   NOT-RUN (python3 not installed)'; RC=3; return 0; }; python3 -I -B "$HERE/$1" "${@:2}"; }
