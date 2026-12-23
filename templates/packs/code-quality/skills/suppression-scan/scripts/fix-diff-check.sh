#!/usr/bin/env bash
# fix-diff-check.sh <base>: what a fix did to the guards around it (used by /quality-fix, step 6). Read-only.
# Prints three groups: assertions removed or changed, suppressions or escapes added, tool config or baselines touched.
# Exit: 0 all three empty, 1 something to explain or revert, 2 bad base, 3 ripgrep with PCRE2 missing.
set -u
export LC_ALL=C
[ $# -eq 1 ] && git rev-parse --verify -q "$1^{commit}" >/dev/null || { echo "usage: fix-diff-check.sh <base commit>" >&2; exit 2; }
rg --pcre2-version >/dev/null 2>&1 || { echo "NOT-RUN: ripgrep with PCRE2 is not installed; read git diff -U0 $1 by hand"; exit 3; }
A=$(git diff -U0 "$1" | rg -n --pcre2 '^-(?!--)[^\n]*\b(?:expect|assert\w*|should\w*|verify|t\.(?:Error|Fatal)\w*)\b' -)
S=$(git diff -U0 "$1" | rg -n --pcre2 '^\+(?!\+\+).*(?:eslint-disable|@ts-(?:ignore|expect-error|nocheck)|#\s*noqa|#\s*type:\s*ignore|//\s*nolint|@SuppressWarnings|#\[allow\(|\bas\s+any\b|:\s*any\b|\bas\s+unknown\s+as\b|pragma:\s*no\s*cover|istanbul\s+ignore)' -)
C=$(git diff --stat "$1" -- '**/eslint.config.*' '**/.eslintrc*' '**/tsconfig*.json' '**/pyproject.toml' '**/ruff.toml' '**/.golangci.*' '**/phpstan.neon*' '**/*-baseline.*' '**/eslint-suppressions.json')
echo "== assertions removed or changed"; [ -z "$A" ] || printf '%s\n' "$A"
echo "== suppressions or escapes added"; [ -z "$S" ] || printf '%s\n' "$S"
echo "== tool config or baselines touched"; [ -z "$C" ] || printf '%s\n' "$C"
[ -z "$A$S$C" ]
