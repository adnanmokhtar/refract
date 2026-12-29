#!/usr/bin/env bash
# PostToolUse hook (Edit|Write|MultiEdit) — auto-formats the edited file.
# Stack-agnostic: detects the project's formatter and runs it on the touched file.
# Always exits 0 — formatting must never block the agent (lint gating lives in post-edit-check.sh).
#
# Opt out per project: create .claude/.no-format

set -uo pipefail

[ -f ".claude/.no-format" ] && exit 0

payload=$(cat)
file_path=$(echo "$payload" | sed -n 's/.*"file_path"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n1)

[ -z "$file_path" ] && exit 0
[ ! -f "$file_path" ] && exit 0

run() { "$@" >/dev/null 2>&1 || true; }   # never fail the hook

# A formatter that only happens to be on this machine is not the project's: it runs when a folder between the file and
# here holds its config, else every edit would restyle lines nobody asked about.
configured() {  # <file glob> | <file>::<pattern in it> …
  local d pat here; here=$(pwd -P); d=$(cd "$(dirname "$file_path")" 2>/dev/null && pwd -P) || return 1
  while :; do
    for pat in "$@"; do
      case "$pat" in
        *::*) grep -qsE -- "${pat#*::}" "$d/${pat%%::*}" && return 0 ;;
        *) compgen -G "$d/$pat" >/dev/null && return 0 ;;
      esac
    done
    [ "$d" != "$here" ] && [ "$d" != / ] && [ ! -e "$d/.git" ] || return 1
    d=$(dirname "$d")
  done
}

case "$file_path" in
  *.ts|*.tsx|*.js|*.jsx|*.mjs|*.cjs|*.json|*.css|*.scss|*.html|*.vue|*.svelte)
    if command -v biome >/dev/null 2>&1 && configured 'biome.json*'; then
      run biome format --write "$file_path"
    elif configured '.prettierrc*' 'prettier.config.*' 'package.json::"prettier"[[:space:]]*:'; then
      if command -v prettier >/dev/null 2>&1; then
        run prettier --write "$file_path"
      elif command -v npx >/dev/null 2>&1; then
        run npx --no-install prettier --write "$file_path"
      fi
    fi
    ;;
  *.py)
    if command -v ruff >/dev/null 2>&1 && configured ruff.toml .ruff.toml 'pyproject.toml::^\[tool\.ruff' '.pre-commit-config.yaml::ruff-format'; then
      run ruff format "$file_path"
    elif command -v black >/dev/null 2>&1 && configured 'pyproject.toml::^\[tool\.black' '.pre-commit-config.yaml::black'; then
      run black -q "$file_path"
    fi
    ;;
  *.dart)
    command -v dart >/dev/null 2>&1 && run dart format "$file_path"
    ;;
  *.go)
    command -v gofmt >/dev/null 2>&1 && run gofmt -w "$file_path"
    ;;
  *.rs)
    command -v rustfmt >/dev/null 2>&1 && run rustfmt "$file_path"
    ;;
  *.rb)
    command -v rubocop >/dev/null 2>&1 && configured .rubocop.yml && run rubocop -A "$file_path"
    ;;
esac

exit 0
