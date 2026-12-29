#!/usr/bin/env bash
# PreToolUse hook (Edit|Write|MultiEdit) — path-scoped rule injection.
#
# Rules in .claude/rules/ come in two tiers:
#   • always-loaded  — no `paths:` frontmatter; Claude Code loads them at launch,
#                      imported by CLAUDE.md or not, so they cost tokens every session.
#   • path-scoped    — carry `paths:` frontmatter (a YAML list of globs). Claude Code
#                      loads one when it READS a matching file; this hook injects it,
#                      as additionalContext, when Claude EDITS one — covering a new
#                      file or an edit made without a read first.
#
# Context-only: always exits 0, never blocks. Needs jq to build the JSON safely;
# degrades to a silent no-op without it. Per-session dedup (keyed on session_id)
# means a rule is injected once, not on every matching edit.
#
# WORKTREES. The hook runs in the session's checkout, but card work edits files in a git
# worktree elsewhere on disk. The path is made relative to the checkout that HOLDS the file, and
# the rules are read from that checkout's `.claude/rules/` (the session's only when the worktree
# has none) — `_edit-root.sh`. Matching against `$PWD` alone injected 0 of 11 rules in a worktree.
#
# Opt out per project: create .claude/.no-path-rules

# No pipefail: `printf … | grep -q` ends the writer early on a match, and with pipefail that match reads as a
# miss — always on a text over the pipe's buffer (64 KB), now and then on a short one under load.
set -u
# Windows: jq ends its lines with CRLF there, unless told not to.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || ! type -P jq >/dev/null || if command jq -bn 1 >/dev/null 2>&1; then jq() { command jq -b "$@"; }; else jq() { command jq "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"; }; fi # -b came in 1.7

[ -f ".claude/.no-path-rules" ] && exit 0
command -v jq >/dev/null 2>&1 || exit 0
. "$(dirname "${BASH_SOURCE[0]}")/_edit-root.sh" 2>/dev/null || {
  echo "inject-path-rules: .claude/hooks/_edit-root.sh is missing — no path rule was injected for this edit. Re-run apply-baseline-sync.sh to restore it." >&2
  exit 1
}

payload=$(cat)
file_path=$(printf '%s' "$payload" | jq -r '.tool_input.file_path // empty' 2>/dev/null || true)
session_id=$(printf '%s' "$payload" | jq -r '.session_id // empty' 2>/dev/null || true)
session_id=$(refract_safe_id "$session_id")   # used as a directory name below
[ -z "$file_path" ] && exit 0

# Repo-relative to the checkout holding the file, so globs like "src/api/**" match in a worktree.
refract_edit_root "$file_path" || exit 0
[ -f "$HOOK_PROJECT/.claude/.no-path-rules" ] && exit 0
RULES_DIR=$(refract_edit_path ".claude/rules") || exit 0
[ -d "$RULES_DIR" ] || exit 0
rel="$HOOK_REL"

# glob → anchored ERE. Handles **/  /**  **  *  and literal dots.
glob_to_re() {
  local g="$1"
  g=${g//./\\.}
  g=${g//\*\*\//$'\x01'}   # **/
  g=${g//\/\*\*/$'\x02'}   # /**
  g=${g//\*\*/$'\x03'}     # **
  g=${g//\*/[^\/]*}        # *  → single segment
  g=${g//$'\x01'/(.*\/)?}
  g=${g//$'\x02'/(\/.*)?}
  g=${g//$'\x03'/.*}
  # {ts,tsx} → (ts|tsx). A brace group is ordinary glob syntax and appears throughout this
  # framework's rules, but in an ERE `{…}` is an interval expression — `\.{ts,tsx}` is INVALID,
  # grep errors out, the match silently fails, and the rule injects on no edit at all. That is the
  # same dead-rule outcome this file's header describes fixing for three other value shapes; the
  # brace form was the fourth.
  while [ "${g#*\{}" != "$g" ] && [ "${g#*\}}" != "$g" ]; do
    _pre=${g%%\{*}; _rest=${g#*\{}; _alts=${_rest%%\}*}; _post=${_rest#*\}}
    g="${_pre}(${_alts//,/|})${_post}"
  done
  printf '^%s$' "$g"
}

# Extract the glob list from a rule's frontmatter (empty if none).
#
# 🔴 READS `globs:` AS WELL AS `paths:`, AND EVERY VALUE SHAPE ANYONE WRITES.
#
# This read ONLY `paths:` followed by a `- item` block list. Three other shapes are in active
# use across this framework, and every one of them produced a rule that loaded NEVER:
#
#   globs: a/**/*.ts, "b/**"        <- what Phase 4.2 extraction writes (inline, key `globs:`)
#   paths: ["a/**", "b/**"]         <- what scope-rules.sh used to write (flow sequence)
#   paths:                          <- the only shape this function used to understand
#     - "a/**"
#
# The failure is silent because the OTHER half of the system is more permissive:
# wire-rule-imports.sh and audit-setup.sh C2u both test `^(paths|globs):`, so they correctly
# drop such a rule from the CLAUDE.md always-loaded imports. This hook then could not read its
# globs, so it never injected it either. Both tiers disown the rule while the file sits on disk
# looking configured.
#
# 📏 MEASURED on the reference monorepo: 8 of its 9 scoped rules were dead — base-classes, cache,
# controllers, database, dtos-mappers, events, module-structure, multi-tenancy — 3,427 tok of
# PROJECT-SPECIFIC rules, the ones extracted from that codebase and the most valuable in the
# install. They had been excluded from every turn's context and injected on no turn at all.
#
# Being liberal in what this accepts is the correct asymmetry: the budget side already treats
# all these shapes as "scoped", so anything it recognises must be readable here, or the rule
# falls between them.
rule_globs() {
  awk '
    function emit_inline(v,   n, i, parts) {
      gsub(/^[[:space:]]*\[|\][[:space:]]*$/, "", v)
      n = split(v, parts, ",")
      for (i = 1; i <= n; i++) {
        gsub(/^[[:space:]]+|[[:space:]]+$/, "", parts[i])
        gsub(/^["'\'']|["'\'']$/, "", parts[i])
        if (parts[i] != "") print parts[i]
      }
    }
    NR==1 && $0 !~ /^---[[:space:]]*$/ { exit }
    /^---[[:space:]]*$/ { d++; if (d==2) exit; next }
    d==1 && /^(paths|globs):/ {
      inp=1
      rest=$0; sub(/^(paths|globs):[[:space:]]*/, "", rest)
      if (rest != "") emit_inline(rest)
      next
    }
    d==1 && inp && /^[[:space:]]*-[[:space:]]*/ {
      line=$0; sub(/^[[:space:]]*-[[:space:]]*/,"",line);
      gsub(/^["'\'']|["'\'']$/,"",line); if (line!="") print line; next }
    d==1 && inp && /^[^[:space:]-]/ { inp=0 }
  ' "$1"
}

# Rule body (everything after the closing frontmatter fence).
rule_body() { awk 'f{print} /^---[[:space:]]*$/{c++; if(c==2)f=1}' "$1"; }

context=""
for rule in "$RULES_DIR"/*.md; do
  [ -e "$rule" ] || continue
  globs=$(rule_globs "$rule")
  [ -z "$globs" ] && continue          # no paths: → always-loaded, skip
  matched=0
  while IFS= read -r g; do
    [ -z "$g" ] && continue
    printf '%s' "$rel" | grep -qE "$(glob_to_re "$g")" && { matched=1; break; }
  done <<< "$globs"
  [ "$matched" = 1 ] || continue

  # Per-session dedup: inject each rule at most once per session.
  name=$(basename "$rule")
  if [ -n "$session_id" ]; then
    mdir="${TMPDIR:-/tmp}/claude-pathrules/$session_id"
    mkdir -p "$mdir" 2>/dev/null || true
    [ -e "$mdir/$name" ] && continue
    : > "$mdir/$name" 2>/dev/null || true
  fi
  context+="[$name — path-scoped rule, applies to $rel]"$'\n'
  context+="$(rule_body "$rule")"$'\n\n'
done

[ -z "$context" ] && exit 0
jq -cn --arg ctx "$context" \
  '{hookSpecificOutput:{hookEventName:"PreToolUse",additionalContext:$ctx}}'
exit 0
