#!/usr/bin/env bash
# Status line — keeps the #1 constraint (context usage) and session state visible.
# Claude Code feeds session JSON on stdin. Prints: dir • branch • model • context% • cost.
# Robust with or without jq.

set -uo pipefail
# Windows: jq ends its lines with CRLF there, unless told not to.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || ! type -P jq >/dev/null || if command jq -bn 1 >/dev/null 2>&1; then jq() { command jq -b "$@"; }; else jq() { command jq "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"; }; fi # -b came in 1.7
input=$(cat)

get() { # get <jq-path> <sed-key>
  if command -v jq >/dev/null 2>&1; then
    echo "$input" | jq -r "$1 // empty" 2>/dev/null
  else
    echo "$input" | sed -n "s/.*\"$2\"[[:space:]]*:[[:space:]]*\"\([^\"]*\)\".*/\1/p" | head -n1
  fi
}
getnum() {
  if command -v jq >/dev/null 2>&1; then
    echo "$input" | jq -r "$1 // empty" 2>/dev/null
  else
    echo "$input" | sed -n "s/.*\"$2\"[[:space:]]*:[[:space:]]*\([0-9.]*\).*/\1/p" | head -n1
  fi
}

cur_dir=$(get '.workspace.current_dir' 'current_dir')
[ -z "$cur_dir" ] && cur_dir="$PWD"
dir=$(basename "$cur_dir")
model=$(get '.model.display_name' 'display_name')
pct=$(getnum '.context_window.used_percentage' 'used_percentage')
cost=$(getnum '.cost.total_cost_usd' 'total_cost_usd')

branch=""
if git -C "$cur_dir" rev-parse --git-dir >/dev/null 2>&1; then
  branch=$(git -C "$cur_dir" branch --show-current 2>/dev/null)
  [ -z "$branch" ] && branch="detached"
fi

line="📁 $dir"
[ -n "$branch" ] && line="$line  ⎇ $branch"
[ -n "$model" ] && line="$line  🤖 $model"
[ -n "$pct" ] && line="$line  🧠 $(awk -v p="$pct" 'BEGIN{printf "%d", p}')%"
[ -n "$cost" ] && line="$line  💲$(awk -v c="$cost" 'BEGIN{printf "%.2f", c}')"

echo "$line"
