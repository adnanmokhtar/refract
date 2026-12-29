#!/usr/bin/env bash
# lint-tool-scoping.sh — every agent, skill and command must declare the tools it may use,
# and an advisory agent must not hold a writing tool.
#
# WHY. A subagent with no `tools:` inherits the full tool surface. That shipped 124 agents —
# 55 reviewers, 15 auditors, 17 architects among them — holding Write, Edit and every other
# tool, while their own Output contracts return a report or a design and touch no file. The
# cost is not only blast radius: an agent that CAN edit is an agent that sometimes edits
# instead of reporting, which is the failure this framework's review agents exist to prevent.
#
# Four rules, each one a defect that actually shipped:
#   1. DECLARED     — every agent `tools:`, every SKILL.md / command `allowed-tools:`.
#   2. VOCABULARY   — a tool name outside the known set is a typo that silently grants nothing.
#   3. AGENT FORM   — agent `tools:` must be the comma-STRING form. apply-adapter-sync.sh's
#                     opencode_normalize_agent_frontmatter matches `^tools:[[:space:]]*[A-Za-z]`
#                     to convert it into OpenCode's `tools:\n  read: true` map; a YAML-list
#                     value skips that arm and ships an agent OpenCode rejects at load
#                     (audit-adapter-coverage.sh already scores that file as NOT covered).
#   4. ADVISORY RO  — an agent whose role suffix is advisory (reviewer / auditor / architect /
#                     …) must not declare Write, Edit, MultiEdit or NotebookEdit. Three agents
#                     legitimately append one ledger line; they are named in ADVISORY_WRITE_OK
#                     below with the reason, so the exception is reviewable rather than silent.
#                     A judge (`reviewer`, `auditor`, `critic`, `verifier`, `arbiter`, `integrity`)
#                     is never exempt: a judge that can edit is the builder grading itself.
#
#   5. DISPATCH     — a command whose body dispatches, invokes or spawns a named agent must hold
#                     `Task`, and one that offers `--fix` must hold Write or Edit. Without them the
#                     dispatch silently runs inline in the caller (or not at all) and `--fix` cannot
#                     write: /audit-knowledge shipped both ways (learning eval D3, IR-9, 2026-10-19),
#                     and ten other commands named `dispatch \`<agent>\`` with no Task when this rule landed.
#
# Usage:   lint-tool-scoping.sh [--repo-root=<dir>] [--quiet]
# Exit:    1 if any rule is violated; 0 otherwise.

set -uo pipefail
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ${OSTYPE:-} != msys ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
export LC_ALL=C

# Symlink-resolved: ~/.claude/scripts/<name> links into this repo (see CONTRIBUTING
# § "Scripts run from two places"). Gate: lint-setup-contracts.sh Rule 10.
_ss="${BASH_SOURCE[0]}"
while [ -L "$_ss" ]; do _sd="$(cd -P "$(dirname "$_ss")" && pwd)"; _ss="$(readlink "$_ss")"; case "$_ss" in /*) ;; *) _ss="$_sd/$_ss" ;; esac; done
REPO_ROOT="$(cd -P "$(dirname "$_ss")/.." && pwd)"; unset _ss _sd
QUIET=0
while [ $# -gt 0 ]; do
  case "$1" in
    --repo-root=*) REPO_ROOT="${1#*=}"; shift ;;
    --quiet) QUIET=1; shift ;;
    *) echo "unknown arg: $1" >&2; exit 2 ;;
  esac
done
cd "$REPO_ROOT" 2>/dev/null || { echo "no such repo root: $REPO_ROOT" >&2; exit 2; }

red()   { [ "$QUIET" = 1 ] || printf '\033[31m%s\033[0m\n' "$*"; }
green() { [ "$QUIET" = 1 ] || printf '\033[32m%s\033[0m\n' "$*"; }

ERRORS=0
fail() { red "✗ $*"; ERRORS=$((ERRORS+1)); }

# The tool surface an artifact may name. A name outside this set grants nothing at load
# time and reads as a working restriction — worse than declaring no restriction at all.
KNOWN='Read|Write|Edit|MultiEdit|NotebookEdit|Grep|Glob|Bash|BashOutput|KillShell|Task|Skill|WebFetch|WebSearch|TodoWrite|SlashCommand|AskUserQuestion'
# MCP tools are named by their server, so no fixed list can hold them: `mcp__<server>` (every tool
# of that server), `mcp__<server>__<tool>`, or `mcp__<server>__*`. The shape is checked; a server
# name with a typo still grants nothing, which is the user's MCP config to resolve, not this lint's.
MCP='mcp__[A-Za-z0-9_-]+(__([A-Za-z0-9_-]+|\*))?'

# Role suffixes whose Output contract is a report or a design, never a file.
ADVISORY='reviewer|auditor|critic|verifier|architect|analyst|detector|detective|investigator|watcher|finder|sentry|integrity|guardian|arbiter|synthesizer|seo|strategist|planner|modeler|tester|scout|profiler'

# Advisory agents that DO write, each for one narrow reason. Keep this list short and stated.
#   pattern-emergence-watcher — appends promoted patterns to the dynamic-pattern index
#   product-analyst         — delivery run writer: ai/runs/<id>/requirements.md (+ the QA draft) only
#   architect               — delivery run writer: design.md, quality-attributes.md, threat-model.md, ADRs only
#                             (both are W-own-paths roles in the proposal's roster; artifact-ownership.sh
#                              denies every other path they try, so the narrow reason is enforced, not stated)
ADVISORY_WRITE_OK='pattern-emergence-watcher|product-analyst|architect'
# align-gate-auditor and align-ledger-auditor left this list on 2026-12-20: an auditor or reviewer
# never holds a writing tool. The gate's PASS line is returned and /align-gate appends it.

WRITING='Write|Edit|MultiEdit|NotebookEdit'

# Role suffixes that JUDGE someone else's work. No ADVISORY_WRITE_OK entry reaches them.
JUDGE='reviewer|review|auditor|audit|critic|verifier|arbiter|integrity'

# Read one frontmatter key's raw value ("" when absent).
fm_value() {
  awk -v k="$2" '
    NR==1 && /^---[[:space:]]*$/ { fm=1; next }
    fm && /^---[[:space:]]*$/    { exit }
    fm && index($0, k ":") == 1  { sub("^" k ":[[:space:]]*", ""); print; exit }
  ' "$1"
}

# Every tool name in a value, one per line. Handles "A, B" and "[A, B]".
tool_names() { printf '%s' "$1" | tr -d '[]' | tr ',' '\n' | sed 's/^[[:space:]]*//;s/[[:space:]]*$//' | grep -v '^$'; }

check_vocabulary() {  # $1=file $2=value $3=key
  local t
  while IFS= read -r t; do
    [ -n "$t" ] || continue
    grep -qE "^($KNOWN|$MCP)$" <<<"$t" || fail "$1: $3 names an unknown tool '$t'"
  done <<< "$(tool_names "$2")"
}

AGENTS=0; SKILLS=0; CMDS=0

# ── Agents ────────────────────────────────────────────────────────────────
while IFS= read -r f; do
  [ -f "$f" ] || continue
  AGENTS=$((AGENTS+1))
  name="$(basename "$f" .md)"; role="${name##*-}"
  val="$(fm_value "$f" tools)"
  if [ -z "$val" ]; then fail "$f: no \`tools:\` — inherits the full tool surface"; continue; fi
  # Rule 3: the comma-string form is what the OpenCode sync converts.
  case "$val" in
    \[*) fail "$f: \`tools:\` is a YAML list; apply-adapter-sync.sh only converts the comma-string form" ;;
  esac
  check_vocabulary "$f" "$val" "tools:"
  # Rule 4. A judge is matched on the WHOLE name, any segment (plan-critic-v2, security-review),
  # not only the last one: a suffix-only match let a versioned or renamed judge hold Edit.
  holds_write=0
  grep -qE "(^|[, ])($WRITING)([, ]|$)" <<<"$val" && holds_write=1
  if grep -qE "(^|-)($JUDGE)(-|$)" <<<"$name"; then
    [ "$holds_write" = 1 ] \
      && fail "$f: '$name' is a judge and holds a writing tool — a judge returns findings and never edits what it judges"
  elif grep -qE "^($ADVISORY)$" <<<"$role" && [ "$holds_write" = 1 ]; then
    grep -qE "^($ADVISORY_WRITE_OK)$" <<<"$name" \
      || fail "$f: advisory role '$role' holds a writing tool — it returns a report, not a file"
  fi
done <<< "$(find . -path ./.git -prune -o -path '*/agents/*.md' -type f -print 2>/dev/null | grep -v '/tests/')"

# ── Skills ────────────────────────────────────────────────────────────────
while IFS= read -r f; do
  [ -f "$f" ] || continue
  SKILLS=$((SKILLS+1))
  val="$(fm_value "$f" allowed-tools)"
  if [ -z "$val" ]; then fail "$f: no \`allowed-tools:\`"; continue; fi
  check_vocabulary "$f" "$val" "allowed-tools:"
done <<< "$(find . -path ./.git -prune -o -name SKILL.md -type f -print 2>/dev/null | grep -v '/tests/')"

# ── Commands ──────────────────────────────────────────────────────────────
while IFS= read -r f; do
  [ -f "$f" ] || continue
  CMDS=$((CMDS+1))
  val="$(fm_value "$f" allowed-tools)"
  if [ -z "$val" ]; then fail "$f: no \`allowed-tools:\`"; continue; fi
  check_vocabulary "$f" "$val" "allowed-tools:"
done <<< "$(find . -path ./.git -prune -o -path '*/commands/*.md' -type f -print 2>/dev/null | grep -v '/tests/')"

# ── Rule 5: dispatch needs Task, --fix needs a writing tool ────────────────
r5="$(python3 - <<'PYR5' 2>&1
import glob, os, re
agents = set(os.path.basename(p)[:-3] for p in glob.glob('templates/**/agents/*.md', recursive=True) + glob.glob('agents/*.md'))
agents.discard('README')
names = '|'.join(sorted(map(re.escape, agents), key=len, reverse=True)) or 'x^'
disp = re.compile(r'\b(dispatch(?:es|ed|ing)?|invoke[sd]?|spawn(?:s|ed)?)\b[^.\n|]{0,50}?(?:`@?|@)(' + names + r')\b', re.I)
files = sorted(set(f for f in glob.glob('**/commands/*.md', recursive=True) if '/tests/' not in f and '/worktrees/' not in f)
               | set(glob.glob('templates/*-baseline/.claude/commands/*.md')))
for f in files:
    s = open(f, encoding='utf-8').read()
    m = re.match(r'---\n(.*?)\n---', s, re.S)
    fm, body = (m.group(1), s[m.end():]) if m else ('', s)
    at = re.search(r'^allowed-tools:\s*(.*)$', fm, re.M)
    tools = at.group(1) if at else ''
    if not tools:
        continue                                   # rule 1 already reports it
    h = disp.search(body)
    if h and not re.search(r'\b(Task|Agent)\b', tools):
        print('%s: dispatches an agent (%r) but allowed-tools has no Task' % (f, h.group(0)[:60]))
    if re.search(r'`--fix\b', body) and not re.search(r'\b(Write|Edit|MultiEdit)\b', tools):
        print('%s: offers --fix but allowed-tools has no Write or Edit' % f)
PYR5
)"
if [ -n "$r5" ]; then while IFS= read -r l; do fail "$l"; done <<< "$r5"; fi

# A scan that read no agent proves nothing about agents: a moved directory or a broken find
# would otherwise print a green line over an empty set.
[ "$AGENTS" -gt 0 ] || fail "read 0 agents under $REPO_ROOT — the scan found nothing to check, which is not a pass"

if [ "$ERRORS" -eq 0 ]; then
  green "✓ tool scoping: $AGENTS agents, $SKILLS skills, $CMDS commands all declare a scoped tool set"
  exit 0
fi
red "tool-scoping: $ERRORS violation(s)"
exit 1
