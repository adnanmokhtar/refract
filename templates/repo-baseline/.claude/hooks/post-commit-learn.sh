#!/usr/bin/env bash
# post-commit-learn.sh — runs after each git commit
# Scans the commit's diff for learnable signals; queues findings for the next session
# to surface (does NOT block the commit; learning is async).
#
# CONTRACT: the files this writes (ai/dynamic/changelog.md, ai/dynamic/.review-queue)
# MUST be .gitignored. A post-commit hook that writes a TRACKED file makes a clean
# working tree impossible (commit -> this appends -> dirty -> commit -> ...).
# setup-project Phase 4.1 enforces those .gitignore entries.
#
# HOW IT RUNS, AND THE ONE CASE LEFT TO A PERSON. This is a GIT hook, not a Claude Code hook:
# `.claude/git-hooks/post-commit` execs it, and `/setup-project` Phase 4.1 wires that shim ON by
# default — `core.hooksPath=.claude/git-hooks`, or a managed block in `.husky/post-commit`. It needs
# no marker: a project with `ai/dynamic/` gets it, one without exits on the first check below.
# Setup does NOT wire it when `core.hooksPath` already points at the project's own directory, or a
# hand-written `.git/hooks/post-commit` exists: that file is the project's code, and appending to it
# unasked could change what its other steps do. Setup prints the line to add there instead; until
# a person adds it, this never runs, and `ai/dynamic/.review-queue` stays empty.
# A commit made in a linked worktree runs that worktree's copy and appends to that worktree's
# gitignored `ai/dynamic/changelog.md` and `.review-queue`, which go when the worktree is removed.

set -uo pipefail

DYNAMIC_DIR="ai/dynamic"
[ ! -d "$DYNAMIC_DIR" ] && exit 0   # Project not yet using the learning system.

CHANGELOG="$DYNAMIC_DIR/changelog.md"

# Get the just-made commit info
if ! git rev-parse --git-dir >/dev/null 2>&1; then
  exit 0
fi

COMMIT_HASH=$(git rev-parse --short HEAD)
COMMIT_MSG=$(git log -1 --pretty=%s)
COMMIT_DATE=$(git log -1 --pretty=%cd --date=format:'%Y-%m-%d %H:%M')
FILES_CHANGED=$(git diff-tree --no-commit-id --name-only -r HEAD | wc -l | tr -d ' ')

# Skip merge commits + commits with no file changes (defensive)
if [ "$FILES_CHANGED" = "0" ]; then
  exit 0
fi

# Append to changelog
{
  echo ""
  echo "### $COMMIT_DATE — $COMMIT_HASH — $COMMIT_MSG"
  echo "Files: $FILES_CHANGED"
  git diff-tree --no-commit-id --name-only -r HEAD | head -10 | sed 's/^/  - /'
  [ "$FILES_CHANGED" -gt 10 ] && echo "  (+ $(( FILES_CHANGED - 10 )) more)"
} >> "$CHANGELOG"

# If commit is large (>5 files) or touches many modules, queue a pattern-emergence review
QUEUE_FILE="$DYNAMIC_DIR/.review-queue"
if [ "$FILES_CHANGED" -gt 5 ]; then
  echo "$COMMIT_HASH | pattern-emergence-watcher | large-commit ($FILES_CHANGED files)" >> "$QUEUE_FILE"
fi

CODE=('*.ts' '*.tsx' '*.js' '*.jsx' '*.py' '*.dart' '*.go' '*.java' '*.kt' '*.cs' '*.php' '*.rb' '*.swift')
added() { git diff HEAD~1 HEAD -- "$@" 2>/dev/null | grep -E '^\+[^+]'; }

# Detect potential new entities by scanning for new type declarations
NEW_ENTITIES=$(added "${CODE[@]}" \
  | grep -oE '^\+((export|public|abstract|final|sealed|data|default) )*(class|interface|type|enum|struct) [A-Z][a-zA-Z]+' \
  | awk '{print $NF}' \
  | sort -u)

if [ -n "$NEW_ENTITIES" ]; then
  echo "$COMMIT_HASH | knowledge-curator | new-entities ($(echo "$NEW_ENTITIES" | tr '\n' ',' | sed 's/,$//'))" >> "$QUEUE_FILE"
fi

# Detect potential convention drift: a debug print, an `any` type, a swallowed error
DRIFT_HINTS=""
has_added() { local pat=$1; shift; added "$@" | grep -E -- "$pat" >/dev/null; }
if has_added 'console\.log' '*.ts' '*.tsx' '*.js' '*.jsx'; then
  DRIFT_HINTS="$DRIFT_HINTS console.log-added"
fi
if has_added '^\+[[:space:]]*(print|debugPrint)\(' '*.py' '*.dart'; then
  DRIFT_HINTS="$DRIFT_HINTS print-added"
fi
if has_added ': any([^A-Za-z0-9_]|$)' '*.ts' '*.tsx'; then
  DRIFT_HINTS="$DRIFT_HINTS any-type-added"
fi
if has_added 'catch.*\{[^}]*\}' '*.ts' '*.tsx' '*.js' '*.jsx' '*.dart' \
  || added '*.py' | tr '\n' ' ' | grep -E 'except[^:+]*:[[:space:]]*(\+[[:space:]]*)?pass([^A-Za-z0-9_]|$)' >/dev/null; then
  DRIFT_HINTS="$DRIFT_HINTS swallowed-catch"
fi

if [ -n "$DRIFT_HINTS" ]; then
  echo "$COMMIT_HASH | convention-drift-detector |$DRIFT_HINTS" >> "$QUEUE_FILE"
fi

# Detect new dependencies: a line with a version added to a manifest
NEW_DEPS=$({
  added package.json | sed -nE 's/^\+[[:space:]]*"([^"]+)":[[:space:]]*"[\^~]?[0-9].*/\1/p'
  added 'requirements*.txt' | sed -nE 's/^\+([A-Za-z0-9._-]+)(\[[^]]*\])?[[:space:]]*[=~<>!]=.*/\1/p'
  added pyproject.toml | sed -nE 's/^\+[[:space:]]*"([A-Za-z0-9._-]+)(\[[^]]*\])?[[:space:]]*[=~<>!]=.*/\1/p; s/^\+([A-Za-z0-9._-]+)[[:space:]]*=[[:space:]]*"[\^~].*/\1/p'
  added pubspec.yaml | sed -nE 's/^\+  ([a-z0-9_]+):[[:space:]]*\^?[0-9].*/\1/p'
} | head -5 | tr '\n' ',' | sed 's/,$//')
if [ -n "$NEW_DEPS" ]; then
  echo "$COMMIT_HASH | knowledge-curator | new-deps ($NEW_DEPS)" >> "$QUEUE_FILE"
fi

# Always exit 0 — learning is best-effort, never blocks commits
exit 0
