#!/usr/bin/env bash
# decision-record-scan.sh [root] : where ADRs live, their status, both ends of a supersession, dead ones cited (engine adr-index.py)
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

# 0-4. The engine: home detection, status parse in every shape above, reciprocity, current citations, chosen option.
python3 -I "$KS/decision-record-scan/scripts/adr-index.py" . > "$RUN/adr.tsv" 2> "$RUN/adr.ledger"
echo "adr-index exit $? (0 clean · 1 rows · 2 blocked)"; cat "$RUN/adr.ledger"; cut -f1-7 "$RUN/adr.tsv"
python3 -I "$KS/decision-record-scan/scripts/adr-index.py" . --list > "$RUN/adr-list.tsv"      # id, file, status, superseded-by, supersedes
HOME_DIR=$(awk -F'\t' 'NR==2{print $2}' "$RUN/adr-list.tsv" | sed 's#/[^/]*$##'); echo "ADR home: ${HOME_DIR:-none}"

# Cross-checks.
if [ -n "$HOME_DIR" ]; then
  # 1. Status lines in every shape: the count must equal the engine's parsed statuses.
  rg -c -i --pcre2 '^\s*(?:[-*]\s*)?\**Status\**\s*:|^#{1,4}\s*Status\s*$|[·|]\s*\**Status\**\s*:' -g '[0-9]*.md' "$HOME_DIR" | wc -l; echo "rg 1 exit ${PIPESTATUS[0]}"
  # 2. Supersede wording: every hit is an end of a pair the engine checks both ways.
  rg -n -i 'supersed' -g '[0-9]*.md' "$HOME_DIR" > "$RUN/g2.txt"; echo "rg 2 exit $? ($(wc -l < "$RUN/g2.txt" | tr -d ' ') lines)"
fi
# 0. Installed artifacts that name ai/decisions/ (the engine groups them into one root-cause row).
[ -d .claude ] && { rg -l '(^|[^/\w])ai/decisions/' -g '*.md' .claude > "$RUN/g0.txt"; echo "rg 0 exit $? ($(wc -l < "$RUN/g0.txt" | tr -d ' ') files)"; }
