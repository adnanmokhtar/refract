#!/usr/bin/env bash
# knowledge-ref-scan.sh [root] : paths, symbols, commands, ids and markers the knowledge files name that resolve to nothing (engine knowledge-refs.py)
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
  .claude/codebase-profile.md .cursor .github/copilot-instructions.md .github/instructions; do [ -e "$p" ] && ROOTS+=("$p"); done
[ ${#ROOTS[@]} -gt 0 ] || { echo "§1-§6 N/A: no knowledge layer (no CLAUDE.md, AGENTS.md, ai/ or .claude/)"; exit 0; }
H=(-g '!**/ai/audits/**' -g '!**/ai/incidents/**' -g '!**/ai/runs/**' -g '!**/ai/migration/**' -g '!**/*_history.md' -g '!**/CHANGELOG*' -g '!**/node_modules/**')

# 1-6. The engine: scope (P-3, P-10, P-21), resolution (P-6), history (DOCER, ReCite), commands (P-23), markers.
python3 -I "$KS/knowledge-ref-scan/scripts/knowledge-refs.py" . > "$RUN/refs.tsv" 2> "$RUN/refs.ledger"
echo "knowledge-refs exit $? (0 clean · 1 rows · 2 blocked)"; cat "$RUN/refs.ledger"; cut -f1-8 "$RUN/refs.tsv"
#    Per-site rows for the fix command, and the info rows (abbreviations, outputs, ambiguous suffixes) for a reviewer:
python3 -I "$KS/knowledge-ref-scan/scripts/knowledge-refs.py" . --expand --all > "$RUN/refs-sites.tsv" 2>/dev/null

# Cross-checks: the engine must not be quieter than a plain search.
# 5. Framework paths written into installed artifacts (the anchor header names Refract's apply-anchors.sh).
rg -n --pcre2 '`(?:scripts/[\w.-]+\.(?:sh|py)|\.claude/_codebase-scan\.md|templates/[\w./-]+)`' -g '*.md' "${ROOTS[@]}" "${H[@]}" > "$RUN/g5.txt"
echo "rg 5 exit $? ($(wc -l < "$RUN/g5.txt" | tr -d ' ') lines; each must be a KN-05 site or a path the project really has)"
# 6. Marker lines per file, fenced examples included: a file whose count is not 2 is read against the engine's §6 rows.
rg -c '^<!-- project-specific:(start|end) -->' -g '*.md' "${ROOTS[@]}" "${H[@]}" > "$RUN/g6.txt"
echo "rg 6 exit $?"; awk -F: '$NF != 2' "$RUN/g6.txt"
# 3. Backticked package-manager commands and slash commands the engine resolves.
rg -n --pcre2 '`(?:pnpm|npm|yarn|bun)\s+(?:run\s+)?[A-Za-z][\w:.-]*' -g '*.md' "${ROOTS[@]}" "${H[@]}" > "$RUN/g3.txt"
echo "rg 3 exit $? ($(wc -l < "$RUN/g3.txt" | tr -d ' ') script lines)"
