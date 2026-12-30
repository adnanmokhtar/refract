#!/usr/bin/env bash
# doc-structure-scan.sh [root] : docs against docs: links, anchors, the docs gate, ADRs, changelog, translations, nav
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

DC="${DC:-$here/../../doc-drift-scan/scripts/doc-claims.py}"; NETWORK="${NETWORK:-}"
OUT="$(mktemp -d "${TMPDIR:-/tmp}/doc-structure.XXXXXX")"; export GIT_OPTIONAL_LOCKS=0 CI=true DO_NOT_TRACK=1; : > "$OUT/stamp"
ck() { [ "$2" -lt 2 ] || echo "$1 BLOCKED (rg exit $2) — the class is blocked, never 0 hits"; }
python3 -I "$DC" . --lanes=links,linksin,adr,changelog,i18n,placeholders,nav,gates --out="$OUT/run" > "$OUT/claims.tsv" 2> "$OUT/ledger.txt"
echo "doc-claims exit $? — 0 clean · 1 candidates (not a failure) · 2 BLOCKED: read the ledger's last line"; cat "$OUT/ledger.txt"
cut -f2,3 "$OUT/claims.tsv" | sort | uniq -c | sort -rn
X=(-g '!**/node_modules/**' -g '!**/{dist,build,vendor,.venv,target,site,_build}/**' -g '!ai/**' -g '!.claude/**' -g '!**/{test,tests,fixtures,testdata}/**')
# S1. Every docs gate and its silencing option (§4), in CI, scripts and site configs only: the lines read before believing a green docs job.
#     --hidden: CI lives under .github/ and rg skips dot-directories without it (0 hits that read as "no gate").
G=(-g '.github/workflows/*.{yml,yaml}' -g '.gitlab-ci.yml' -g '.circleci/*.yml' -g '**/package.json' -g 'docusaurus.config.*' -g 'mkdocs.{yml,yaml}' -g 'book.toml' -g '**/conf.py' -g '**/Makefile' -g 'justfile' -g '.pre-commit-config.yaml' -g 'typedoc.json' -g 'lefthook.yml')
rg -n --hidden --pcre2 'onBroken(?:Links|Anchors|MarkdownLinks)\s*:|^strict\s*:|^\s+anchors\s*:\s*\w+|warning-policy|lychee|markdown-link-check|markdownlint|rumdl|\bremark\s+[-.\x27"]|remark-validate-links|sphinx-build|SPHINXOPTS|mkdocs\s+build|mdbook\s+(?:build|test)|treat(?:Validation)?WarningsAsErrors|oasdiff|openapi-diff|spectral\s+lint|fail\s*:\s*false|continue-on-error\s*:\s*true' "${G[@]}" -g '!**/node_modules/**' .; ck S1 $?
# S2. Links into the docs from code, alerts and config (§5): runbook_url and doc paths in strings.
rg -n --pcre2 'runbook_url\s*:|["\x27`](?:\./)?(?:docs?|runbooks?)/[\w./-]+\.mdx?(?:#[\w-]+)?["\x27`]|/blob/[^/\s"\x27]+/(?:docs?|runbooks?)/' -g '!**/{migrations,migrate,seeds}/**' -g '!*.{md,mdx,lock}' "${X[@]}" .; ck S2 $?
# S3. Declared locales and translation markers (§10–§12).
rg -n --pcre2 '\blocales\s*:|defaultLocale|^\s*-\s*locale\s*:|locale_dirs|fallback_to_default|source[-_ ]?commit\s*:|translated_from_sha' -g '*.{js,ts,mjs,yml,yaml,py,toml,md,mdx}' "${X[@]}" .; ck S3 $?
# Tool lanes: lychee offline (exit 2 = broken links, 1/3 = lychee failed), then the online lane only with NETWORK=1.
if command -v lychee >/dev/null; then lychee --offline --include-fragments --no-progress --format json --output "$OUT/lychee.json" './**/*.md' './**/*.mdx' >/dev/null 2>&1
  r=$?; case $r in 0) echo "lychee offline ran: 0 broken";; 2) echo "lychee offline ran: broken links in $OUT/lychee.json";; *) echo "lychee BLOCKED (exit $r: tool or config error)";; esac
  if [ -n "$NETWORK" ]; then lychee --include-fragments --no-progress --accept '200..=299,403,429' --format json --output "$OUT/lychee-net.json" './**/*.md' >/dev/null 2>&1; echo "lychee online exit $? (DL-3: no --cache here, it writes .lycheecache into the tree; rerun failures once before reporting)"; else echo "§3 N/A (offline by default; NETWORK=1 runs it)"; fi
else echo "lychee NOT-RUN (not installed) — the engine's links lane is the oracle"; fi
if [ -x node_modules/.bin/markdownlint-cli2 ] && ls .markdownlint* >/dev/null 2>&1; then node_modules/.bin/markdownlint-cli2 "**/*.md" "#node_modules" > "$OUT/mdl.txt" 2>&1; r=$?; [ $r -ge 2 ] && echo "markdownlint BLOCKED (exit $r)" || echo "markdownlint ran: exit $r (only MD042/MD051/MD052 rows feed §1–§2; style is NIT)"; else echo "markdownlint NOT-RUN (no config or binary)"; fi
if command -v kacl-cli >/dev/null && [ -f CHANGELOG.md ]; then kacl-cli verify --json > "$OUT/kacl.json" 2>&1; echo "kacl-cli exit $? = error count (0 valid)"; else echo "kacl-cli NOT-RUN — the engine's changelog lane is the oracle"; fi
find . -newer "$OUT/stamp" -type f -not -path './node_modules/*' -not -path './.git/*' | head -3; echo "write check done (empty = nothing written)"
echo "== rows: $OUT/claims.tsv (first 200)"; head -200 "$OUT/claims.tsv"
