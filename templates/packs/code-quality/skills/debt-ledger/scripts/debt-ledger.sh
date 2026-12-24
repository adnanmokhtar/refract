#!/usr/bin/env bash
# debt-ledger.sh: markers and deprecated declarations for the debt ledger. Read-only; prints <file:line>, never a verdict.
# Usage: debt-ledger.sh [root]     Exit: 0 ran, 2 bad root, 3 ripgrep missing or built without PCRE2.
set -u
export LC_ALL=C
cd "${1:-.}" 2>/dev/null || { echo "no such folder: ${1:-.}" >&2; exit 2; }
rg --pcre2-version >/dev/null 2>&1 || { echo "NOT-RUN: ripgrep with PCRE2 is not installed; search for TODO, FIXME, HACK, XXX and deprecated by hand"; exit 3; }
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/dist/**' -g '!**/build/**' -g '!**/.next/**' -g '!**/target/**' -g '!**/.venv/**'
   -g '!**/{generated,__generated__}/**' -g '!*.{lock,snap,map,svg}' -g '!*.min.*'
   -g '!*.{md,mdx}' -g '!**/{fixtures,__fixtures__,testdata}/**')   # prose and fixtures are not code that runs
run() { rg "$@"; local c=$?; [ "$c" -le 1 ] || echo "FAILED (rg exit $c): this group is blocked, never clean"; }
echo "== 1 markers with no (owner, date)"
run -n --pcre2 '\b(TODO|FIXME|HACK|XXX)\b(?!.*\((@?\w+),?\s*\d{4})' "${X[@]}" .
echo; echo "== 1 markers with an owner and a date (compliant: confirm the date has not passed)"
run -n --pcre2 '\b(TODO|FIXME|HACK|XXX)\b(?=.*\((@?\w+),?\s*\d{4})' "${X[@]}" .
echo; echo "== 3 deprecated declarations and warnings (then find their callers)"
run -n --pcre2 '@[Dd]eprecated|DeprecationWarning|\[Obsolete\b|#\[deprecated|^\s*//\s*Deprecated:|@typing_extensions\.deprecated|@warnings\.deprecated' "${X[@]}" .
exit 0
