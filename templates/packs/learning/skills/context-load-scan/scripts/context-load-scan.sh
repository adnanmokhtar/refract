#!/usr/bin/env bash
# context-load-scan.sh [root] : what loads every session and what it costs (engine load-budget.py; MEMORY_DIR=<dir> adds MEMORY.md)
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

# 1-5. The engine: effective lines, import closure, rule frontmatter, loader budgets, AGENTS.md selection,
#      vague lexicon (advisory), oracle census sha vs HEAD, approval stamp, hidden-Unicode handoff.
python3 -I "$KS/context-load-scan/scripts/load-budget.py" . ${MEMORY_DIR:+--memory-dir="$MEMORY_DIR"} > "$RUN/load.tsv" 2> "$RUN/load.ledger"
echo "load-budget exit $? (0 clean · 1 rows · 2 blocked)"; cat "$RUN/load.ledger"; cut -f1-7 "$RUN/load.tsv"
python3 -I "$KS/context-load-scan/scripts/load-budget.py" . --security-list > "$RUN/context-files.txt"   # §5: security's input

# Cross-checks.
# 1a. @imports in the CLAUDE files (the engine follows each to 4 hops).
for c in CLAUDE.md .claude/CLAUDE.md CLAUDE.local.md; do [ -f "$c" ] && { rg -n --pcre2 '(?<![\w`@/])@(?:\.{1,2}/|[\w-]+/)?[\w./-]+\.md\b' "$c"; echo "rg 1a $c exit $?"; }; done
# 1b. Rule scoping as written: `paths:` scopes, `globs:` does not (P-22).
[ -d .claude/rules ] && { rg -l '^paths:' -g '*.md' .claude/rules | wc -l; rg -l '^globs:' -g '*.md' .claude/rules; echo "rg 1b exit $?"; }
# 2. Is AGENTS.md imported?
[ -f AGENTS.md ] && [ -f CLAUDE.md ] && { rg -n '@AGENTS\.md' CLAUDE.md; echo "rg 2 exit $? (1 = not imported; check for a symlink: ls -l CLAUDE.md AGENTS.md)"; }
# 5. Bidi overrides and zero-widths in context files (a handoff count; LRM/RLM in RTL text is legitimate, P-26).
rg -n --pcre2 '[\x{202A}-\x{202E}\x{2066}-\x{2069}\x{200B}-\x{200D}\x{2060}\x{FEFF}]' -g '*.md' -g '*.mdc' . -g '!**/node_modules/**' > "$RUN/g5.txt"
echo "rg 5 exit $? ($(wc -l < "$RUN/g5.txt" | tr -d ' ') lines; handed to security, never graded here)"
