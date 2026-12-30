#!/usr/bin/env bash
# doc-sample-scan.sh [root] : every code fence, the harness that should run it, CI, and spec examples
# Every row is a candidate, never a finding. A § or number that opens a row is the class in SKILL.md.
# A tool or lane that did not run prints NOT-RUN, BLOCKED or N/A with the reason: that is never a clean result.
# Writes nothing into the root; working files go to a new folder under $TMPDIR. bash 3.2 and later.
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
here="$(cd "$(dirname "$0")" && pwd)"
root="${1:-.}"; cd "$root" 2>/dev/null || { echo "NOT-RUN: no such folder: $root" >&2; exit 2; }
command -v rg >/dev/null 2>&1 || echo "NOT-RUN: ripgrep (rg) is not installed: every search below prints BLOCKED. Read the files with the questions in SKILL.md."

DC="${DC:-$here/../../doc-drift-scan/scripts/doc-claims.py}"
OUT="$(mktemp -d "${TMPDIR:-/tmp}/doc-sample.XXXXXX")"; export GIT_OPTIONAL_LOCKS=0 CI=true DO_NOT_TRACK=1 REDOCLY_TELEMETRY=off NEXT_TELEMETRY_DISABLED=1; : > "$OUT/stamp"
ck() { [ "$2" -lt 2 ] || echo "$1 BLOCKED (rg exit $2) — the class is blocked, never 0 hits"; }
python3 -I "$DC" . --lanes=embeds,specex --fences="$OUT/fences" > "$OUT/claims.tsv" 2> "$OUT/ledger.txt"
echo "doc-claims exit $? — 0 clean · 1 candidates (DC-3 / DA-2 rows) · 2 BLOCKED"; tail -4 "$OUT/ledger.txt"; cut -f2,3 "$OUT/claims.tsv" | sort | uniq -c
[ -f "$OUT/fences/fences.tsv" ] || { mkdir -p "$OUT/fences"; : > "$OUT/fences/fences.tsv"; echo "fences BLOCKED (no fences.tsv): §1 and §2 are blocked, never clean"; }
awk -F'\t' 'NR>1{print $5, $4}' "$OUT/fences/fences.tsv" | sort | uniq -c | sort -rn | head -12        # kind · language
X=(-g '!**/node_modules/**' -g '!**/{dist,build,vendor,.venv,target,coverage}/**' -g '!ai/**' -g '!.claude/**')
# P1. Sample harnesses the repo configured (§4).
rg -n --pcre2 '\-\-doctest-(?:glob|modules)|doctest_optionflags|pytest[-_]examples|pytest-markdown-docs|\-\-markdown-docs|\bSybil\(|phmdoctest|typescript-docs-verifier|twoslash|mdbook\s+test|^\s*doctest\s*=\s*false|\bembedme\b|markdown-code-runner|\bdoctest_file\b' -g '*.{toml,ini,cfg,json,yml,yaml,py,js,ts,mjs,exs}' -g '**/Makefile' "${X[@]}" .; ck P1 $?
# P2. CI steps that could run them (§4): direct, or through a package script that turbo / pnpm -r / nx run.
#     --hidden: .github/ and .circleci/ are dot-directories rg skips without it (0 hits would read as "no CI runs it").
rg -n --hidden --pcre2 '\-\-doctest-glob|pytest[-_]examples|\-\-markdown-docs|typescript-docs-verifier|mdbook\s+test|cargo\s+test(?!\s+--lib)|embedme\s+--verify|\bpytest\b|\bturbo\s+run\b|\bnx\s+run-many\b|\bpnpm\s+(?:-r\s+|--recursive\s+)?(?:run\s+)?test\b|\bmix\s+test\b|\bgo\s+test\b' -g '.github/workflows/*.{yml,yaml}' -g '.gitlab-ci.yml' -g '.circleci/*.yml' -g '.pre-commit-config.yaml' .; ck P2 $?
# P3. Doctest prompts in docs (§2): a --doctest-glob run over docs with none tests nothing (pytest exit 5).
rg -c --pcre2 '^\s*>>>\s' -g '*.{md,mdx,rst,txt}' -g '!**/CHANGELOG*' "${X[@]}" .; ck P3 $?
# §1 Python: syntax of every candidate fence, no writes (ast.parse, not py_compile).
awk -F'\t' '$5=="candidate" && $4 ~ /^(py|python|python3)$/ {print $1}' "$OUT/fences/fences.tsv" | while read -r f; do
  python3 -I -B -c 'import ast,sys; ast.parse(open(sys.argv[1]).read())' "$OUT/fences/$f" 2> "$OUT/$f.err" || echo "§1 py syntax FAIL $f: $(tail -1 "$OUT/$f.err")"; done
# §1 TS: each candidate against the nearest package tsconfig, with the repo's own tsc (no install: NOT-RUN, never PASS).
TSC=""; [ -x node_modules/.bin/tsc ] && TSC="$PWD/node_modules/.bin/tsc"
awk -F'\t' '$5=="candidate" && $4 ~ /^(ts|typescript|tsx)$/ {print $1"\t"$2}' "$OUT/fences/fences.tsv" | while IFS="$(printf '\t')" read -r f doc; do
  [ -n "$TSC" ] || { echo "§1 ts NOT-RUN $f (no node_modules/.bin/tsc: install in a scratch copy first)"; continue; }
  d=$(dirname "$doc"); while [ "$d" != "." ] && [ ! -f "$d/tsconfig.json" ]; do d=$(dirname "$d"); done
  [ -f "$d/tsconfig.json" ] || { echo "§1 ts blocked $f (no tsconfig above $doc)"; continue; }
  printf '{"extends":"%s/%s/tsconfig.json","compilerOptions":{"noEmit":true,"incremental":false,"composite":false,"skipLibCheck":true},"include":[],"files":["%s/fences/%s"]}\n' "$PWD" "$d" "$OUT" "$f" > "$OUT/$f.tsconfig.json"
  "$TSC" -p "$OUT/$f.tsconfig.json" > "$OUT/$f.tsc" 2>&1; r=$?; [ $r -eq 0 ] && echo "§1 ts ok $f" || echo "§1 ts exit $r $f: $(grep -m2 'error TS' "$OUT/$f.tsc" | tr '\n' ' ')"; done
# §2 Python doctests in a scratch copy, only when docs carry >>> (exit 5 = nothing collected = NOT-RUN).
PY=python3; [ -x .venv/bin/python ] && PY="$PWD/.venv/bin/python"
if rg -q --pcre2 '^\s*>>>\s' -g '*.{md,rst}' "${X[@]}" . && "$PY" -c 'import pytest' 2>/dev/null; then mkdir "$OUT/copy" && git archive HEAD | tar -x -C "$OUT/copy"
  (cd "$OUT/copy" && "$PY" -m pytest --doctest-glob='*.md' --doctest-glob='*.rst' -p no:cacheprovider -q $(rg -l --pcre2 '^\s*>>>\s' -g '*.{md,rst}' "${X[@]}" .) > "$OUT/doctest.txt" 2>&1); echo "§2 doctest exit $? — 0 pass · 1 failures · 5 NOT-RUN (nothing collected) · other BLOCKED"
else echo "§2 doctest N/A or NOT-RUN (no >>> in docs, or no pytest)"; fi
# §5 tool lane: Redocly (telemetry off) or Spectral with an explicit ruleset; else the engine's specex rows stand.
SPEC=$(rg --files -g '{openapi,swagger}*.{json,yaml,yml}' "${X[@]}" . | head -1)
if [ -n "$SPEC" ] && [ -x node_modules/.bin/redocly ]; then node_modules/.bin/redocly lint "$SPEC" --format=json > "$OUT/redocly.json" 2>&1; echo "§5 redocly exit $? (read no-invalid-*-examples rows only)"
elif [ -n "$SPEC" ] && [ -x node_modules/.bin/spectral ] && ls .spectral.* >/dev/null 2>&1; then node_modules/.bin/spectral lint "$SPEC" -f json > "$OUT/spectral.json" 2>&1; echo "§5 spectral exit $?"
else echo "§5 tool lane NOT-RUN (no spec, or no redocly / spectral with a ruleset installed)"; fi
find . -newer "$OUT/stamp" -type f -not -path './node_modules/*' -not -path './.git/*' | head -3; echo "write check done (empty = nothing written)"
echo "== rows: $OUT/claims.tsv (first 200)"; head -200 "$OUT/claims.tsv"
