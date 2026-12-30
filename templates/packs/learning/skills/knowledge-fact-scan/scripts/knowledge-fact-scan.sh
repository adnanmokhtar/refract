#!/usr/bin/env bash
# knowledge-fact-scan.sh [root] : typed facts, counts, module map, derived files and citations against the lockfile and the tree (engine knowledge-facts.py)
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

[ -n "${BASH_VERSION:-}" ] || { echo "pre-flight: run it with bash (arrays and PIPESTATUS are bash-only)"; exit 2; }
KS="${KS:-$here/../..}"        # installed engines; in the Refract repo itself: templates/packs/learning/skills
RUN="${RUN:-$(mktemp -d "${TMPDIR:-/tmp}/knowledge.XXXXXX")}"; mkdir -p "$RUN"; echo "RUN=$RUN"
export GIT_OPTIONAL_LOCKS=0 DO_NOT_TRACK=1 CI=true
ROOTS=(); for p in CLAUDE.md CLAUDE.local.md AGENTS.md GEMINI.md ai .claude/rules .claude/agents .claude/commands .claude/skills \
  .claude/codebase-profile.md .cursor .github/copilot-instructions.md; do [ -e "$p" ] && ROOTS+=("$p"); done
[ ${#ROOTS[@]} -gt 0 ] || { echo "§1-§7 N/A: no knowledge layer"; exit 0; }
H=(-g '!**/ai/audits/**' -g '!**/ai/incidents/**' -g '!**/ai/runs/**' -g '!**/ai/migration/**' -g '!**/ai/dynamic/**' -g '!**/ai/failures/**'
   -g '!**/*_history.md' -g '!**/CHANGELOG*' -g '!**/node_modules/**')

# 1-7. The engine: typed claims (P-14 and capability lists filtered), lockfile truth, counts, module map,
#      cross-file keys, derived files, citation windows; identical claims grouped (KN-12).
python3 -I "$KS/knowledge-fact-scan/scripts/knowledge-facts.py" . > "$RUN/facts.tsv" 2> "$RUN/facts.ledger"
echo "knowledge-facts exit $? (0 clean · 1 rows · 2 blocked)"; cat "$RUN/facts.ledger"; cut -f1-9 "$RUN/facts.tsv"
python3 -I "$KS/knowledge-fact-scan/scripts/knowledge-facts.py" . --expand > "$RUN/facts-sites.tsv" 2>/dev/null   # one row per site

# Cross-checks: the truth the engine read, and the claims a plain search sees.
# 1a. Driver packages in every manifest (the engine's engine truth).
rg -n --pcre2 '"(?:pg|postgres|mysql2?|mariadb|@mikro-orm/(?:postgresql|mysql|mariadb|sqlite|mongodb)|better-sqlite3|sqlite3|mongoose|mongodb|@prisma/client|typeorm)"\s*:' \
  -g '**/package.json' -g '!**/node_modules/**' . ; echo "rg 1a exit $?"
# 1b. Engine and id-scheme words in the knowledge layer: the engine's row count must be explained against this.
rg -c --pcre2 '\b(?:MySQL|MariaDB|Postgre(?:SQL|s)|SQLite|Mongo(?:DB)?|ULIDs?|UUID\s?v?7)\b' -g '*.md' "${ROOTS[@]}" "${H[@]}" > "$RUN/g1b.txt"
echo "rg 1b exit $? ($(wc -l < "$RUN/g1b.txt" | tr -d ' ') files)"
# 6. Citations of the form path:line (§6 reads each one whose file resolves).
rg -o --pcre2 '`?(?:[\w@.-]+/)*[\w@.-]+\.[A-Za-z0-9]{1,6}:\d+' -g '*.md' "${ROOTS[@]}" "${H[@]}" > "$RUN/g6.txt"
echo "rg 6 exit $? ($(wc -l < "$RUN/g6.txt" | tr -d ' ') citations)"
