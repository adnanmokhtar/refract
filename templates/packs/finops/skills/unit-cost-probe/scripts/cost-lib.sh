# cost-lib.sh: sourced by the script of each finops detector, never run alone.
# It gives: the root check, $OUT (outside the repository), the group header h, the search check ck, and need <tool>.
# Set RUN to a folder outside the repository to keep the tables; set DIRS="apps infra" to search only those folders of the root.
NAME="$1"; cd "${2:-.}" 2>/dev/null || { echo "NOT-RUN: no such folder: ${2:-.}"; exit 2; }
command -v rg >/dev/null 2>&1 || { echo 'NOT-RUN (rg not installed): search by hand with the words on the page'; exit 3; }
rg --pcre2-version >/dev/null 2>&1 || { echo 'NOT-RUN (this rg has no PCRE2): search by hand with the words on the page'; exit 3; }
RUN="${RUN:-$(mktemp -d "${TMPDIR:-/tmp}/$NAME.XXXXXX")}"; OUT="$RUN/$NAME"
mkdir -p "$OUT/none" 2>/dev/null || { echo 'NOT-RUN (no writable temp folder)'; exit 3; }
ROOTS=(.); if [ -n "${DIRS:-}" ]; then ROOTS=($DIRS); fi
RC=0
h() { printf '== §%s\n' "$1"; }
ck() { [ "$2" -lt 2 ] || { echo "   NOT-RUN in part: $1 (rg exit $2)"; RC=3; }; }
need() { command -v "$1" >/dev/null 2>&1 || { echo "   NOT-RUN ($1 not installed)"; RC=3; return 1; }; }
