#!/usr/bin/env bash
# diff-edges.sh: import edges a branch added from its changed files (architectural-diagnosis on a diff).
# Usage: diff-edges.sh [base-ref]     Run from the repository root, after architectural-diagnosis.sh. Works in its own scratch worktree.
set -eu
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
SELF="$(cd "$(dirname "$0")" && pwd)"; HEAD_DIR="${TMPDIR:-/tmp}/arch-diag"
BASE=$(git merge-base "${1:-origin/main}" HEAD)
[ -f "$HEAD_DIR/_dep-graph.json" ] || { echo "run architectural-diagnosis.sh here first" >&2; exit 2; }
T=$(mktemp -d "${TMPDIR:-/tmp}/arch-base.XXXXXX"); W="$T/tree"
git worktree add -q --detach "$W" "$BASE"
trap 'git worktree remove --force "$W"; rm -r "$T"' EXIT
mkdir "$T/tmp"; TMPDIR="$T/tmp" bash "$SELF/architectural-diagnosis.sh" "$W" > "$T/base.txt" || echo "base run: some groups failed (read $T/base.txt before trusting this)"
git diff --name-only --diff-filter=AMR "$BASE"...HEAD > "$T/changed.txt"
python3 -c 'import json,sys;h,b=({(r["from"],r["to"]) for r in json.load(open(p))} for p in sys.argv[1:3]);c=set(open(sys.argv[3]).read().splitlines());n=sorted(e for e in h-b if e[0] in c);print(len(n),"new edges from changed files");[print("  ",*e) for e in n]' "$HEAD_DIR/_dep-graph.json" "$T/tmp/arch-diag/_dep-graph.json" "$T/changed.txt"
