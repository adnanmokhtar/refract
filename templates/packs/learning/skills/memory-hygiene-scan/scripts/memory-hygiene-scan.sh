#!/usr/bin/env bash
# memory-hygiene-scan.sh [root] : learning entries: evidence gone, duplicates, contradictions, stuck states, unreadable format (engine sink-audit.py; MEMORY_DIR=<dir> adds the host memory)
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
SINK_PATHS=(); for p in ai/dynamic ai/failures/_index.md; do [ -e "$p" ] && SINK_PATHS+=("$p"); done
[ ${#SINK_PATHS[@]} -gt 0 ] || { echo "§1-§9 N/A: no learning sinks (ai/dynamic/, ai/failures/_index.md)"; exit 0; }

# 1-9. The engine: declared formats, entries, citations re-resolved, duplicates, polarity pairs, provenance,
#      lifecycle ages, enforcement lookup (lint configs, hooks, CI, tests), consumer contracts, eval count.
python3 -I "$KS/memory-hygiene-scan/scripts/sink-audit.py" . ${MEMORY_DIR:+--memory-dir="$MEMORY_DIR"} > "$RUN/sinks.tsv" 2> "$RUN/sinks.ledger"
echo "sink-audit exit $? (0 clean · 1 rows · 2 blocked)"; cat "$RUN/sinks.ledger"; cut -f1-7 "$RUN/sinks.tsv"

# Cross-checks.
# 0. Entry headings per sink: the engine's `entries` must be explained against this (sections are not entries).
rg -c '^### ' -g '*.md' "${SINK_PATHS[@]}"; echo "rg 0 exit $?"
# 5. State lines as written (column 0): states the engine counts as stuck or non-standard.
rg -o --no-filename '^Status: [A-Z_]+' -g '*.md' "${SINK_PATHS[@]}" | sort | uniq -c; echo "rg 5 exit ${PIPESTATUS[0]}"
# 8. Consumer greps in installed hooks: every one the engine checks, and any it does not know yet.
[ -d .claude/hooks ] && { rg -n --pcre2 'grep[^\n]*"\^[A-Z][a-z]+:[^"]*"[^\n]*ai/(?:dynamic|failures)/' .claude/hooks; echo "rg 8 exit $?"; }
