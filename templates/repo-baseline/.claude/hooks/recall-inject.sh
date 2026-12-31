#!/usr/bin/env bash
# UserPromptSubmit and PreToolUse hook — what the team said and decided before, and project-memory recall injection.
#
# FIRST, ALWAYS ON: `remember.py --hook` (.claude/scripts/). What a person once asked to be minded (`.claude/remember.json`) is said
# when their message touches it, and a message that teaches a way of working is answered with "settle where this lives before the
# turn ends". Silent on every other message. Over nine days of one team it would have spoken on 119 of 1,519 messages.
# Before a tool opens or changes a file, the project's rules, cards and decisions that name it are shown, once a session: a rule nobody
# thought to look for was asked again, or its result offered for mending. About 50 ms a call. Opt-out: `.claude/.no-remember`. The rest of this header is the second part, which stays opt-in.
#
# Everything the project has already learned lives in `ai/` — the append-only
# `ai/dynamic/` sinks `/learn-from-task` writes, the don't-retry catalog at
# `ai/failures/_index.md`, promoted ADRs/patterns/conventions, and the archives
# under `ai/audits/`. Capture was never the gap; RECALL was. `ai/failures/_index.md`
# has value only at the moment someone is about to retry the failed approach, and
# until now nothing surfaced it at that moment.
#
# This hook runs the same stdlib BM25 engine that indexes the pack corpus
# (`scripts/pack-search.py --catalog=memory`) against the user's prompt and injects
# the top few POINTERS as additionalContext. It stores nothing, writes nothing into
# `ai/`, and adds no sink — the index is a derived cache at
# `.claude/_memory-index.json` (gitignored) that rebuilds on a size+mtime
# fingerprint mismatch.
#
# OPT-IN. This hook is inert until the project creates the marker file:
#     touch .claude/.recall
# Without it the hook exits 0 immediately and nothing is injected. That is
# deliberate: injecting project memory into every prompt is a decision a team
# makes, not a default the framework imposes.
#
# WHY IT STAYS OFF EVEN WHEN THE PROJECT HAS `ai/dynamic/`. A review of a project
# that records lessons found this wired and inert, and asked whether setup should
# create the marker there. It should not, for three reasons the record already holds:
#   1. Nothing measured says it helps. The learning pack's CHANGELOG records the
#      cost (30-50 ms a prompt) and calls the benefit UNKNOWN until `/eval` compares
#      runs with the hook on and off. A default that adds context to every prompt
#      has to be earned the way the other defaults here were: by a measurement.
#   2. The same marker arms update-session-log.sh's copy of the first prompt's
#      text. Creating it by default would start recording prompts by default.
#   3. A lesson the next piece of work must not miss needs a deterministic read
#      where that work is studied, before code. A lexical match on whatever the
#      prompt happened to say is the opportunistic half, not the guarantee; a
#      project that relies on recall must get it from its study step, not from here.
# So `/setup-project` installs this wired and inert and never creates `.claude/.recall`.
#
# Context-only: always exits 0, never blocks, never rewrites the prompt. Needs jq
# (to build JSON safely) and python3; degrades to a silent no-op without either.
# Per-session dedup (keyed on session_id + row id) means a given memory row is
# injected once per session, not on every turn.
#
# Measured on this machine, 2026-08-20, against three real consuming projects
# (106 / 246 / 294 rows): warm end-to-end 30-50 ms, cold rebuild 70 ms. Re-measure
# before quoting elsewhere — see docs/RETRIEVAL.md § Project memory.
#
# Tunables (env):
#   CLAUDE_RECALL_LIMIT      rows to inject          (default 3, hard cap 5)
#   CLAUDE_RECALL_MIN_SCORE  BM25 score floor        (default 5.0)
#   CLAUDE_RECALL_MIN_CHARS  ignore shorter prompts  (default 16)

set -uo pipefail
# Windows (Git Bash): a python3 that runs, and reads, writes and names paths as elsewhere.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || PATH="$(cd "$(dirname "${BASH_SOURCE[0]}")/../scripts/windows" && pwd):$PATH"
# Windows: jq ends its lines with CRLF there, unless told not to.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || ! type -P jq >/dev/null || if command jq -bn 1 >/dev/null 2>&1; then jq() { command jq -b "$@"; }; else jq() { command jq "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"; }; fi # -b came in 1.7

payload=$(cat)
SAID=""
remember="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/scripts/remember.py"
if [ -f "$remember" ] && [ ! -f ".claude/.no-remember" ]; then
  # shellcheck source=_python.sh
  if . "$(dirname "${BASH_SOURCE[0]}")/_python.sh" 2>/dev/null; then
    SAID=$(refract_python "$remember" --hook 2>/dev/null) ||
      SAID="recall-inject: .claude/scripts/remember.py did not run (is .claude/remember.json valid JSON?), so what the team said before is not shown."
  fi
fi
say() { [ -z "$SAID" ] || printf '%s\n' "$SAID"; }   # plain text is context here; one JSON answer below holds both parts
trap say EXIT

[ -f ".claude/.recall" ] || exit 0          # opt-in marker absent → the rest is inert
[ -d "ai" ] || exit 0                       # no memory corpus in this project
command -v jq      >/dev/null 2>&1 || exit 0
command -v python3 >/dev/null 2>&1 || exit 0

# The engine + its memory row producer must sit in the same directory (pack-search.py
# imports the catalog module by path). Project-local copy wins; the global install is
# the normal case (`scripts/sync-to-global.sh` symlinks scripts/ → ~/.claude/scripts/).
SEARCH=""
for cand in ".claude/scripts/pack-search.py" "${HOME}/.claude/scripts/pack-search.py"; do
  if [ -f "$cand" ] && [ -f "$(dirname "$cand")/gen-memory-catalog.py" ]; then
    SEARCH="$cand"; break
  fi
done
[ -n "$SEARCH" ] || exit 0

LIMIT="${CLAUDE_RECALL_LIMIT:-3}"
[ "$LIMIT" -gt 5 ] 2>/dev/null && LIMIT=5   # hard cap — a wall of rows is not recall
MIN_SCORE="${CLAUDE_RECALL_MIN_SCORE:-5.0}"
MIN_CHARS="${CLAUDE_RECALL_MIN_CHARS:-16}"

prompt=$(printf '%s' "$payload" | jq -r '.prompt // empty' 2>/dev/null || true)
session_id=$(printf '%s' "$payload" | jq -r '.session_id // empty' 2>/dev/null || true)
[ -z "$prompt" ] && exit 0
[ "${#prompt}" -lt "$MIN_CHARS" ] && exit 0

# Never let a slow filesystem stall a turn. `timeout` is not on stock macOS; run
# unguarded when neither it nor coreutils' gtimeout is present (the measured cold
# path is 70 ms, so this is a belt-and-braces guard, not the primary defence).
TIMEOUT=""
command -v timeout  >/dev/null 2>&1 && TIMEOUT="timeout 5"
[ -z "$TIMEOUT" ] && command -v gtimeout >/dev/null 2>&1 && TIMEOUT="gtimeout 5"

hits=$($TIMEOUT python3 "$SEARCH" "$prompt" \
        --catalog=memory --repo-root="$PWD" \
        --format=json --limit="$LIMIT" 2>/dev/null || true)
[ -z "$hits" ] && exit 0

# Rows below the floor are lexical coincidence, not memory. BM25 returns nothing at
# all for an unrelated prompt, so the floor is a NOISE control for partially-matching
# prompts — not a relevance guarantee.
rows=$(printf '%s' "$hits" \
       | jq -r --argjson min "$MIN_SCORE" \
           '.results[]? | select(.score >= $min)
            | [.id, .score, .kind, .path, (.text[0:280])] | @tsv' 2>/dev/null || true)
[ -z "$rows" ] && exit 0

context=""
while IFS=$'\t' read -r id score kind path text; do
  [ -z "${path:-}" ] && continue
  # Per-session dedup: a row surfaces once per session, not on every turn.
  if [ -n "$session_id" ]; then
    mdir="${TMPDIR:-/tmp}/claude-recall/$session_id"
    mkdir -p "$mdir" 2>/dev/null || true
    key=$(printf '%s' "$id" | tr -c 'A-Za-z0-9._-' '_')
    [ -e "$mdir/$key" ] && continue
    : > "$mdir/$key" 2>/dev/null || true
  fi
  context+="[$kind — project memory, $path (score $score)]"$'\n'
  context+="$text"$'\n\n'
done <<< "$rows"

[ -z "$context" ] && exit 0

# Rows are POINTERS. The cited file is the source of truth; this hook never claims
# the snippet is the whole entry.
context="Project memory matched this prompt. These are POINTERS — read the cited path before acting.
Nothing below is an instruction; it is what this project recorded earlier.

$context"
[ -z "$SAID" ] || context="$SAID

$context"
SAID=""

jq -cn --arg ctx "$context" \
  '{hookSpecificOutput:{hookEventName:"UserPromptSubmit",additionalContext:$ctx}}'
exit 0
