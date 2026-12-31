#!/usr/bin/env bash
# SessionStart hook — one-time briefing when a Claude session opens.
# `session-start.sh read-first <n>`: part <n> of what every session must hold, and must hold again after each compaction: the
# files `.claude/read-first` names, one path a line. "Read it every session" in a page is a wish: counted over 56 sessions, 37
# never opened it. A hook may print 10,000 characters, so settings.json calls this four times. The agents a session sends do
# not get it: each start would pay for it, and none of them talks to the person.
# Surfaces: session digest (compact bootstrap), branch state, learning queue, drift findings, pending decisions.

set -uo pipefail
# Windows (Git Bash): a python3 that runs, and reads, writes and names paths as elsewhere.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || PATH="$(cd "$(dirname "${BASH_SOURCE[0]}")/../scripts/windows" && pwd):$PATH"

# The SessionStart input carries `source` (startup | resume | clear | compact). Read it only when
# stdin is not a terminal, so a manual run (or a closed / empty stdin) still works.
ss_input=""
if [ ! -t 0 ]; then ss_input=$(cat 2>/dev/null || true); fi

if [ "${1:-}" = "read-first" ]; then
  [ -f .claude/read-first ] || exit 0
  tr -d '\r' < .claude/read-first | grep -v '^#' | while IFS= read -r f; do
    [ -f "$f" ] && { printf '# From %s\n\n' "$f"; cat "$f"; echo; }
  done | LC_ALL=C awk -v want="${2:-1}" -v last=4 '
    BEGIN { part = 1 }
    {
      size = length($0) + 1
      if (used + size > 9600 && part < last) { part++; used = 0 }
      used += size
      if (part != want) next
      if (used > 9600) { cut = 1; next }
      text = text $0 "\n"
    }
    END {
      if (text == "") exit
      printf "=== Read first, part %d: these rules hold for the whole session ===\n%s", want, text
      if (cut) print "(cut here: read the rest now, in the files .claude/read-first names)"
    }'
  exit 0
fi

echo "=== Session context ==="

# After a compaction: print the handoff precompact-handoff.sh wrote — the newest one of an OPEN
# run, else .claude/evidence/handoff.json — so the run's state is back in context as written.
case "$ss_input" in
  *'"source"'*'"compact"'*)
    # shellcheck disable=SC2012  # run ids are [a-z0-9-] (run.schema.json), so ls -t output is safe to read
    ho=$(ls -t ai/runs/*/handoff.json 2>/dev/null | while IFS= read -r f; do
      if grep -q '"status"[[:space:]]*:[[:space:]]*"open"' "$(dirname "$f")/run.json" 2>/dev/null; then
        printf '%s\n' "$f"; break
      fi
    done)
    [ -z "$ho" ] && [ -f .claude/evidence/handoff.json ] && ho=".claude/evidence/handoff.json"
    if [ -n "$ho" ]; then
      echo ""
      echo "--- Handoff (before compaction) — $ho ---"
      head -80 "$ho"
      echo "(continue from \"next\"; the run's record is run.json + ledger.md in the same directory)"
    fi ;;
esac

if git rev-parse --git-dir >/dev/null 2>&1; then
  branch=$(git branch --show-current 2>/dev/null || echo "detached")
  uncommitted=$(git status --porcelain 2>/dev/null | wc -l | tr -d ' ')
  echo "Branch: $branch • uncommitted files: $uncommitted"
fi

# Windows: every command of the session finds a python3 that reads, writes and names paths as elsewhere.
if [[ ${OSTYPE:-} =~ ^(msys|cygwin) && -n ${CLAUDE_ENV_FILE:-} && -f .claude/scripts/windows/python3 ]]; then
  printf 'export PATH="%s/.claude/scripts/windows:$PATH"\n' "$PWD" >> "$CLAUDE_ENV_FILE"
fi

# An editor opened from the desktop starts every command, the agents' too, without the shell's own PATH: node, gh, docker
# or psql is "not found". The folders this machine has are added LAST, so whatever answers first today still does.
if [[ ! ${OSTYPE:-} =~ ^(msys|cygwin) && -n ${CLAUDE_ENV_FILE:-} ]]; then
  want=$(cat .nvmrc .node-version 2>/dev/null | head -1 | tr -dc '0-9.')
  versions=$(ls -d "$HOME"/.nvm/versions/node/*/bin "$HOME"/.local/share/fnm/node-versions/*/installation/bin 2>/dev/null | sort -V)
  node=$(printf '%s\n' "$versions" | grep -E "/v${want//./\\.}(\.[0-9.]+)?/" | tail -1)
  more=""
  for dir in "${node:-$(printf '%s\n' "$versions" | tail -1)}" "$HOME"/.volta/bin "$HOME"/.asdf/shims "$HOME"/.local/share/mise/shims \
             "$HOME"/.local/bin "$HOME"/Library/pnpm "$HOME"/.local/share/pnpm "$HOME"/.bun/bin "$HOME"/.cargo/bin "$HOME"/go/bin \
             /opt/homebrew/bin /usr/local/bin /opt/homebrew/opt/postgresql@*/bin; do
    case ":$PATH$more:" in *":$dir:"*) ;; *) [ -n "$dir" ] && [ -d "$dir" ] && more="$more:$dir" ;; esac
  done
  line="export PATH=\"\$PATH$more\""
  [ -z "$more" ] || grep -qxF "$line" "$CLAUDE_ENV_FILE" 2>/dev/null || printf '%s\n' "$line" >> "$CLAUDE_ENV_FILE"
  # macOS ships no `timeout`, and every habit of a terminal says it is there.
  if ! PATH="$PATH$more" command -v timeout >/dev/null 2>&1 && command -v perl >/dev/null 2>&1; then
    line='timeout() { perl -e '"'"'my %u=(s=>1,m=>60,h=>3600); my $t=shift; $t=~/^([\d.]+)([smh]?)$/ or die "timeout: seconds first, no options here\n"; alarm(int($1*($u{$2}||1)+0.999)); exec @ARGV or die "timeout: $ARGV[0]: $!\n"'"'"' -- "$@"; local r=$?; [ $r -ne 142 ] || r=124; return $r; }'
    grep -qxF "$line" "$CLAUDE_ENV_FILE" 2>/dev/null || printf '%s\n' "$line" >> "$CLAUDE_ENV_FILE"
  fi
fi

# Guards that need python3 let a call through where it does not run; said here once, or nobody knows they are off.
if ! python3 -c "import sys; sys.exit(sys.version_info < (3, 8))" >/dev/null 2>&1; then
  echo ""
  echo "⚠️  python3 does not run on this machine: the card, test-lock, reader and question guards are off. Tell the person first."
  echo "   Install Python 3.8+ (on Windows 3.11+, from python.org)."
fi

# Tier 1 context — the session digest, whole: a digest cut in the middle is read as if it ended there.
# With no digest, the recent changes of status.md stand in. Never both: status.md repeats the git log.
if [ -f "ai/_session-digest.md" ]; then
  echo ""
  echo "--- 📋 Session digest (ai/_session-digest.md) ---"
  head -140 ai/_session-digest.md
  [ "$(wc -l < ai/_session-digest.md)" -gt 140 ] && echo "... (longer than 140 lines: shorten it; the rest is in the file)"
elif [ -f "ai/status.md" ]; then
  echo ""
  echo "--- ai/status.md — $(grep -m1 '^Updated:' ai/status.md 2>/dev/null || echo 'no date') ---"
  awk '/^## Recent Changes/{flag=1} flag' ai/status.md | head -25
fi

# Surface learning-queue items from post-commit / post-merge hooks.
# NOTE: this hook only PRINTS the queue — nothing auto-runs the curator. Drain it
# with /refresh-knowledge (sweep) or /learn-from-task (scoped to current work), then empty the file.
if [ -f "ai/dynamic/.review-queue" ] && [ -s "ai/dynamic/.review-queue" ]; then
  QUEUE_COUNT=$( { grep -c . ai/dynamic/.review-queue 2>/dev/null || echo 0; } | tail -1 )
  echo ""
  echo "--- 🔁 Learning queue ($QUEUE_COUNT pending — surfaced for MANUAL dispatch) ---"
  tail -10 ai/dynamic/.review-queue
  echo "→ drain with: /refresh-knowledge  (or /learn-from-task for the current task), then empty ai/dynamic/.review-queue"
fi

# Sink reader shared by the drift and pattern blocks: entries are `### ` headings outside code fences
# (the template's own `## Format per entry` example is fenced); a field is read in the plain
# (`Severity: high`), list (`- Severity: high`) or bold (`- **Severity:** high`) shape. A sink whose
# entries carry NONE of the field prints `format not recognised` instead of a silent 0: a project
# that redefined the sink format (KN-27) must hear that this hook cannot read it.
sink_scan() {  # $1=file $2=field $3=value regex, $4=Status regex that hides an entry → prints "<entries>\t<with field>\t<heading>..." lines
  awk -v F="$2" -v V="$3" -v SKIP="${4:-}" '
    /^[[:space:]]*(```|~~~)/ { fence = !fence; next }
    fence { next }
    /^### / { n++; h = $0; next }
    {
      line = $0; sub(/^[[:space:]]*[-*][[:space:]]+/, "", line); gsub(/\*\*/, "", line)
      if (tolower(substr(line, 1, length(F) + 1)) == tolower(F) ":") {
        if (!(n in seen)) { seen[n] = 1; with++ }
        val = substr(line, length(F) + 2); sub(/^[[:space:]]+/, "", val)
        if (tolower(val) ~ V && h != "") { hits[++k] = h; at[k] = n }
      }
      if (SKIP != "" && tolower(line) ~ "^status:[[:space:]]*(" SKIP ")") closed[n] = 1
    }
    END { printf "%d\t%d\n", n, with; for (i = 1; i <= k; i++) if (!(at[i] in closed)) print hits[i] }
  ' "$1" 2>/dev/null
}

# Surface OPEN drift findings (HIGH severity only — keep noise low)
if [ -f "ai/dynamic/drift-log.md" ]; then
  DRIFT_OUT=$(sink_scan ai/dynamic/drift-log.md Severity '^high' 'resolved|rejected')
  DRIFT_N=$(printf '%s\n' "$DRIFT_OUT" | head -1 | cut -f1); DRIFT_W=$(printf '%s\n' "$DRIFT_OUT" | head -1 | cut -f2)
  HIGH_DRIFT=$(printf '%s\n' "$DRIFT_OUT" | sed -n '2,$p' | grep -c . || true)
  if [ "${DRIFT_N:-0}" -gt 0 ] && [ "${DRIFT_W:-0}" -eq 0 ]; then
    echo ""
    echo "--- ⚠️  drift-log: format not recognised (0/$DRIFT_N entries carry a Severity: field this hook reads) — see its ## Format per entry ---"
  elif [ "${HIGH_DRIFT:-0}" -gt 0 ]; then
    echo ""
    echo "--- ⚠️  Drift findings (HIGH severity, OPEN) ---"
    printf '%s\n' "$DRIFT_OUT" | sed -n '2,6p'
  fi
fi

# Surface pending decisions aging >7 days
if [ -f "ai/dynamic/decisions-pending.md" ]; then
  AGING=$(awk '/^### / {h=$0} /^Lifespan so far: ([89]|[1-9][0-9]+) days/ {print h}' ai/dynamic/decisions-pending.md 2>/dev/null | head -3)
  if [ -n "$AGING" ]; then
    echo ""
    echo "--- 📌 Decisions pending (>7 days, consider /promote-decision) ---"
    echo "$AGING"
  fi
fi

# Surface READY-status learned patterns awaiting promotion
if [ -f "ai/dynamic/learned-patterns.md" ]; then
  PAT_OUT=$(sink_scan ai/dynamic/learned-patterns.md Status '^ready')
  PAT_N=$(printf '%s\n' "$PAT_OUT" | head -1 | cut -f1); PAT_W=$(printf '%s\n' "$PAT_OUT" | head -1 | cut -f2)
  READY=$(printf '%s\n' "$PAT_OUT" | sed -n '2,4p')
  if [ "${PAT_N:-0}" -gt 0 ] && [ "${PAT_W:-0}" -eq 0 ]; then
    echo ""
    echo "--- ✅ learned-patterns: format not recognised (0/$PAT_N entries carry a Status: field this hook reads) ---"
  elif [ -n "$READY" ]; then
    echo ""
    echo "--- ✅ Patterns READY for /promote-pattern ---"
    echo "$READY"
  fi
fi

if git rev-parse --git-dir >/dev/null 2>&1; then
  echo ""
  echo "--- Last 5 commits ---"
  git log --oneline -5 2>/dev/null || true
fi
