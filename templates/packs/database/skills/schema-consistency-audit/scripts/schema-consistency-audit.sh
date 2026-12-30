#!/usr/bin/env bash
# schema-consistency-audit.sh: the candidate lists behind this skill's page. Every line printed is a candidate, not a finding.
# Usage: schema-consistency-audit.sh [root]      root defaults to the current folder; paths print relative to it
#   MAX=60   lines shown per group (0 = all); the full list of a longer group stays in the file it names
# Output: one "== <group>: <count>" line per group, its hits under it, "note:" for what a lane could not read.
# Exit: 0 every lane ran, 3 a lane printed NOT-RUN, 2 bad root.
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
HERE="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "${1:-.}" 2>/dev/null || { echo "NOT-RUN: no such folder: ${1:-.}"; exit 2; }
command -v rg >/dev/null 2>&1 || { echo 'NOT-RUN (rg not installed): search by hand with the words on the page'; exit 3; }
rg --pcre2-version >/dev/null 2>&1 || { echo 'NOT-RUN (this rg has no PCRE2): search by hand with the words on the page'; exit 3; }
MAX="${MAX:-60}"; RC=0; G=""; GN=0
RUN="$(mktemp -d "${TMPDIR:-/tmp}/schema-consistency-audit.XXXXXX")" || { echo 'NOT-RUN (no writable temp folder)'; exit 3; }
exec 3>&1 4>&2
g() {   # close the open group (count, hits, notes), then open the one named
  exec 1>&3 2>&4
  if [ -n "$G" ]; then
    n=$(grep -c '' "$RUN/g$GN"); echo "== $G: $n"
    if [ "$MAX" -gt 0 ] && [ "$n" -gt "$MAX" ]; then head -n "$MAX" "$RUN/g$GN" | cut -c1-300; echo "   ... $((n - MAX)) more in $RUN/g$GN"
    elif [ "$MAX" -gt 0 ]; then cut -c1-300 "$RUN/g$GN"; else cat "$RUN/g$GN"; fi
    if grep -q '^NOT-RUN' "$RUN/g$GN"; then RC=3; fi
    if grep -v 'No files were searched' "$RUN/e" | grep -qiE '^(rg|xargs|fatal|python3?|Traceback|.*(command not found|Error)):?'; then echo "   NOT-RUN in part: $(grep -v 'No files were searched' "$RUN/e" | head -n 3 | tr '\n' ' ' | cut -c1-300)"; RC=3
    elif grep -q 'No files were searched' "$RUN/e"; then echo '   note: no file of this lane in the tree'
    elif [ -s "$RUN/e" ]; then sed 's/^ */   note: /' "$RUN/e" | head -n 5; fi
  fi
  G="$1"; GN=$((GN + 1)); if [ -n "$G" ]; then exec 1>"$RUN/g$GN" 2>"$RUN/e"; fi
}

# S1. Where the conventions live (first that exists wins: the person's files, then the measured extract) and PROJECT_KIND (the extract, else the codebase profile).
for f in ai/schema-conventions.md ai/conventions.md _extracted-idioms.md .claude/_extracted-idioms.md; do [ -f "$f" ] && rg -n -i --pcre2 '^#{1,4}\s*(schema|persistence|database|data\s*model|migrations?)\b' "$f"; done
g 'S1 where the conventions live'
for f in _extracted-codebase.md .claude/codebase-profile.md; do [ -f "$f" ] && rg -n -i --pcre2 '\bPROJECT_KIND\b|\b(MikroORM|Prisma|TypeORM|Sequelize|Drizzle|Django|SQLAlchemy|ActiveRecord|Eloquent|Hibernate|GORM|EF Core)\b[^\n]{0,40}\b(Postgres|MySQL|MariaDB|SQLite|SQL Server)' "$f" | head -3; done
# S2. The schema (index-coverage-scan H0's map) profiled per detector, and object-name patterns by the date of the migration that made them.
SM="$HERE/../../index-coverage-scan/scripts/schema-map.py"
g 'S2 schema profile'
if command -v python3 >/dev/null 2>&1 && [ -f "$SM" ] && python3 -I -B "$SM" . > "$RUN/schema.sql"; then grep '^-- schema-map l' "$RUN/schema.sql"
  FACTS="$HERE/../../schema-integrity-scan/scripts/schema-facts.py"      # SQL, Prisma, Django and Rails schemas: the map has no column rows
  if ! grep -qiE '^alter table "[^"]+" add column' "$RUN/schema.sql" && [ -f "$FACTS" ]; then SCHEMA_SQL="$RUN/schema.sql" python3 -I -B "$FACTS" . --columns > "$RUN/columns.sql" && mv "$RUN/columns.sql" "$RUN/schema.sql"; fi
  python3 -I -B "$HERE/schema-profile.py" "$RUN/schema.sql" .
else echo 'S2 NOT-RUN (python3 or schema-map.py absent): profile the schema by reading the migrations'; fi
g ''
exit $RC
