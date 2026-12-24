#!/usr/bin/env bash
# PostToolUse hook — runs lint/type-check scoped to the edited file.
# Customize LINT_CMD below for your stack.
#
# The linter runs from the checkout that holds the file (`_edit-root.sh`), so a file in a git
# worktree is linted with that worktree's config and its own node_modules, not the session
# checkout's. A worktree with no installed linter is skipped, like a project without one.
#
# A project whose `.claude/testing.json` names a `card` check is skipped: that one command lints every
# changed file once, when the code is whole. Started per edit, the linter loads the whole project's
# config each time: 6 to 12 seconds an edit, 22 minutes over the 208 edits of one large card.

set -uo pipefail

# Read hook payload from stdin (Claude Code passes JSON)
payload=$(cat)
file_path=$(echo "$payload" | sed -n 's/.*"file_path"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n1)

[ -z "$file_path" ] && exit 0
[ ! -f "$file_path" ] && exit 0

if . "$(dirname "${BASH_SOURCE[0]}")/_edit-root.sh" 2>/dev/null; then
  case "$file_path" in /*) ;; *) file_path="$PWD/$file_path" ;; esac
  refract_edit_root "$file_path" || exit 0
  cd "$HOOK_PROJECT" || exit 0
  file_path="$HOOK_REL"
fi

grep -qE '"card"[[:space:]]*:[[:space:]]*"[^"]' .claude/testing.json 2>/dev/null && exit 0

# Only check source files — adjust extensions to taste
case "$file_path" in
  *.ts|*.tsx|*.js|*.jsx|*.mjs|*.cjs)
    # No local eslint → skip, like ruff/golangci-lint below. Without this, npx fails on every edit.
    [ -f "package.json" ] && [ -x node_modules/.bin/eslint ] || exit 0
    if command -v npx >/dev/null 2>&1; then
      npx --no-install eslint "$file_path" 2>&1 1>&2 || exit 2
    elif command -v bunx >/dev/null 2>&1; then
      bunx --no-install eslint "$file_path" 2>&1 1>&2 || exit 2
    fi
    ;;
  *.py)
    if command -v ruff >/dev/null 2>&1; then
      ruff check "$file_path" 2>&1 || exit 2
    fi
    ;;
  *.go)
    if command -v golangci-lint >/dev/null 2>&1; then
      golangci-lint run "$file_path" 2>&1 || exit 2
    fi
    ;;
  *.rs)
    # cargo check runs on the whole crate; skipping per-file
    ;;
esac

exit 0
