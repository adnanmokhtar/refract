#!/usr/bin/env bash
# dead-code-scan.sh: candidates for code nothing reaches, by class (1 to 5). Read-only; prints groups of <file:line>, never a finding.
# Usage: dead-code-scan.sh [root]     Exit: 0 ran, 2 bad root, 3 ripgrep missing or built without PCRE2.
# Works with bash 3.2. The page (SKILL.md) says how to read each group.
set -u
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
HERE="$(cd "$(dirname "$0")" && pwd)"
export LC_ALL=C
cd "${1:-.}" 2>/dev/null || { echo "no such folder: ${1:-.}" >&2; exit 2; }
rg --pcre2-version >/dev/null 2>&1 || { echo "NOT-RUN: every group (ripgrep with PCRE2 is not installed). Search by hand with the page's class list."; exit 3; }
W=$(mktemp -d "${TMPDIR:-/tmp}/dead-code-scan.XXXXXX") || exit 2
trap 'rm -r "$W"' EXIT
say() { printf '\n== %s\n' "$1"; }
exec 3>&2 2>"$W/err"
echo "dead-code-scan: $PWD"
for t in knip vulture deadcode staticcheck debride; do
  [ -x "node_modules/.bin/$t" ] || command -v "$t" >/dev/null 2>&1 || echo "NOT-RUN: $t (not installed): its rules did not look at this tree"
done
echo "files per language (0 = absent, so its groups say nothing):"
# Not production code: vendored, built, tests, specs, mocks, fixtures, stories, migrations, seeds, generated, catalogs, env files, docs, ai/.
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/dist/**' -g '!**/build/**' -g '!**/.next/**' -g '!**/target/**' -g '!**/.venv/**' -g '!**/*.min.*' -g '!**/*.d.ts'
   -g '!**/{test,tests,__tests__,spec,specs,e2e,__mocks__,mocks,fixtures,__fixtures__,testdata,stories,migrations,migrate,seeds,generated,__generated__,locales,i18n}/**'
   -g '!**/*.{spec,test,e2e-spec,mock,stories,test-data,fixture,fixtures}.*' -g '!**/{*_test,*_spec,test_*,conftest}.*' -g '!*.{md,mdx,json,lock,snap,map,svg,yml,yaml,sql,html}' -g '!**/.env*' -g '!docs/**' -g '!ai/**')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(//|/\*|\*(\s|/|$)|#(?!\{)|<!--)')   # drops comment-only lines
# Entry conventions: CLI and tooling folders, framework-loaded files, configs. A file matching these is reached by its runner.
ENTRY='(?:^|/)(?:scripts|bin|tools|cli|cmd)/|(?:\.(?:module|controller|resolver|gateway|processor|consumer|subscriber|listener|handler|entity|orm-entity|config|cli|setup)|(?:^|/)(?:main|server|app|manage|wsgi|asgi|settings|urls|admin|apps|conftest|vite-env))\.\w+$|(?:^|/)[\w.-]*config\.\w+$'
# pages/ app/ routes/ are entries ONLY under a file-based router; in a plain React app a page nothing imports is dead
# (counting them as entries hid 8 dead pages on a real monorepo). An index.* is judged by its folder name, which is what imports name.
rg -q --pcre2 '"(?:next|nuxt|@remix-run/[\w-]+|@react-router/dev|@sveltejs/kit|astro|expo-router|@tanstack/router-plugin|gatsby|@solidjs/start)"\s*:' -g '**/package.json' -g '!**/node_modules/**' . && ENTRY="$ENTRY|/(?:pages|app|routes)/"
for t in ts js py go java kotlin cs rust php ruby; do printf '%-7s %s\n' "$t" "$(rg --files -t "$t" "${X[@]}" . | wc -l)"; done   # 0 = lane absent

# 0. Context: 0a the reachability tools and compiler switches already configured; 0b the entry-point map's loaders
#    that reach files by pattern or by name (a file they load has no importer and is not dead). `js.configs.recommended`
#    turns on no-unused-vars and no-unreachable (gate 4 for §1 locals and §3). A project's own dead-export spec is a lane.
say '0a dead-export tests the project runs'
rg --files -g '*{every-export-is,unused-export,dead-export,dead-code,unimported}*.{test,spec}.{ts,tsx,js,mjs,py}' -g '*{every-export-is,unused-export,dead-export}*.json' -g '!**/node_modules/**' .
say '0a reachability tools and switches configured'
rg -n --pcre2 '"(?:knip|ts-prune|ts-unused-exports|unimported)"\s*:|\b(?:vulture|deadcode|debride|cargo-(?:udeps|machete)|deptry)\b|^\s*-\s*unused\b|\bnoUnused(?:Locals|Parameters)\b|\ballowUnreachableCode\b|\bno-unreachable\b|\bno-constant-condition\b|\bjs\.configs\.recommended\b|\beslint:recommended\b' -g '{package.json,pyproject.toml,setup.cfg,.golangci.y*ml,tsconfig*.json,eslint.config.*,.eslintrc*,Makefile,knip.json*,.knip.json*}' -g '!**/node_modules/**' .
say '0b loaders that reach files by pattern or name'
rg -n --pcre2 '\bimport\.meta\.glob(?:Eager)?\s*(?:<[^>\n]*>)?\s*\(|\brequire\.context\(|\bimportlib\.import_module\(|\b__import__\(|\bClass\.forName\(|\bAssembly\.(?:Load\w*|GetTypes)\b|\bINSTALLED_APPS\b|\bautoload(?:_paths)?\b|\bentities\s*:\s*\[\s*["\x27][^"\x27\n]*\*|\bglob(?:Sync)?\(\s*["\x27][^"\x27\n]*\*' "${X[@]}" . | "${NC[@]}"

# 1. TS / JS source files whose basename no import names, grouped by folder; entry conventions dropped. A folder that a
#    0b loader reads is one group, not N findings. (Other stacks: the tool lane, then this question by hand.)
rg -o --no-filename --pcre2 '(?:\bfrom\s+|\bimport\s*\(\s*|\brequire\s*\(\s*|^\s*import\s+|\bexport\s+\*\s+from\s+)["\x27]\K[^"\x27]+' -t ts -t js -g '!**/node_modules/**' -g '!**/dist/**' . | sed -E 's#.*/##; s#\.(ts|tsx|js|jsx|mjs|cjs)$##' | sort -u > "$W/dcs-imported.txt"
rg -o --no-filename --pcre2 '(?:\bfrom\s+|\bimport\s*\(\s*|\brequire\s*\(\s*|^\s*import\s+|\bexport\s+\*\s+from\s+)["\x27]\K[^"\x27]+' -t ts -t js "${X[@]}" . | sed -E 's#.*/##; s#\.(ts|tsx|js|jsx|mjs|cjs)$##' | sort -u > "$W/dcs-imported-prod.txt"   # production importers only
unnamed() {   # prints "NONE|TEST <file>": no import holds the file's name, or only a test's does (an index.* goes by its folder)
  rg --files -t ts -t js "${X[@]}" . | rg -v --pcre2 "$ENTRY" | awk -v all="$W/dcs-imported.txt" -v prod="$W/dcs-imported-prod.txt" '
    BEGIN { while ((getline l < all) > 0) A[l]; while ((getline l < prod) > 0) P[l] }
    { n = split($0, d, "/"); b = d[n]; sub(/\.[^.]*$/, "", b); if (b == "index") b = d[n-1]; if (!(b in A)) print "NONE " $0; else if (!(b in P)) print "TEST " $0 }'; }
say '1 JS/TS files whose name no import holds, by folder (TEST-ONLY: only tests import it)'
unnamed | sed -E 's#^NONE ##; s#^TEST #TEST-ONLY #' | sed -E 's#/[^/]+$##' | sort | uniq -c | sort -rn
# 1b. The resolver lane: files no PRODUCTION import resolves to (tsconfig paths, workspace exports and barrels resolved, so a dead
#     file cannot hide behind another file's basename — 2 did on a real monorepo). Tests are not importers here.
say '1b files no production import resolves to, by folder'
RK="$HOME/.claude/scripts/rank-source-files.py"; [ -f "$RK" ] || echo "NOT-RUN: 1b (rank-source-files.py is not installed); 1 still matches by file name"
[ -f "$RK" ] && python3 "$RK" . --format json 2>/dev/null | python3 -c 'import json,re,sys; E=re.compile(sys.argv[1]); N=re.compile(r"(^|/)(test|tests|__tests__|spec|specs|e2e|__mocks__|mocks|fixtures|__fixtures__|testdata|stories|migrations|migrate|seeds|generated|__generated__|locales|i18n|docs|ai)/|\.(spec|test|e2e-spec|mock|stories|test-data|fixtures?|d)\.\w+$"); [print(r["path"]) for r in json.load(sys.stdin)["rows"] if r["importers"]==0 and not E.search(r["path"]) and not N.search(r["path"])]' "$ENTRY" | sed -E 's#/[^/]+$##' | sort | uniq -c | sort -rn

# 3. Unreachable statements: 3a a constant condition; 3b a statement at the same indentation right after return / throw /
#    raise / exit / panic (a continuation, a chain or a template line is indented deeper or starts with . or `, so it is skipped).
say '3a constant condition'
rg -n --pcre2 '\b(?:if|while)\s*\(\s*(?:true|false|0|1|null|undefined|!0|!1)\s*\)|^\s*(?:if|elif|while)\s+(?:True|False|0|1|None)\s*:|^\s*if\s+(?:true|false)\s*\{|\bif\s*\(\s*(?:false|true)\s*(?:&&|\|\|)' "${X[@]}" . | "${NC[@]}"
say '3b statement right after return, throw or exit'
rg -n -U --pcre2 '^([ \t]+)(?:(?:return|throw|raise)\b(?:[^\n]*[^\n({\[,=+\-*/&|?:.\\])?|process\.exit\([^)\n]*\);?|os\.Exit\([^)\n]*\)|panic\([^\n]*\)|sys\.exit\([^)\n]*\))[ \t]*\n(?:[ \t]*(?://|#)[^\n]*\n|[ \t]*\n)*\1(?![ \t.`]|\}|\)|\]|case\b|default\b|else\b|elif\b|except\b|finally\b|catch\b|end\b|rescue\b|ensure\b|//|#|/\*|\*)\K[^\n]+' -t ts -t js -t py -t go -t java -t kotlin -t cs -t php -t ruby "${X[@]}" . | "${NC[@]}"

# 4. Feature-flag reads, any SDK shape (LaunchDarkly, Unleash, GrowthBook, OpenFeature, Flagsmith, Statsig, Flipper,
#    env-var flags): the key list that a flag config and a last-evaluation record settle.
say '4 feature-flag reads'
rg -n -o --pcre2 '\b(?:isEnabled|isFeatureEnabled|isOn|isOff|useFlag|useFeature(?:Flag|IsOn|Value)?|boolVariation|variation|getBooleanValue|getFeatureValue|hasFeature|checkGate|feature_enabled|is_enabled|flag_enabled)\s*\(\s*["\x27`][\w.:-]+["\x27`]|\bFlipper\.enabled\?\s*\(\s*:\w+|\b(?:process\.env|import\.meta\.env|os\.environ(?:\.get)?|os\.getenv|ENV|env|config|cfg|settings)\s*[\[.(]\s*["\x27]?(?:FEATURE|FF|FLAG|ENABLE|DISABLE|USE)_\w+' "${X[@]}" . | "${NC[@]}"   # `env.X` / `config.X`: a validated env object

# 5. 5a commented-out code: runs of >= 3 comment lines that parse as statements (count per file, one per run);
#    5b keys in an env template that no source file reads.
say '5a commented-out code, runs per file'
rg -U --count-matches --pcre2 '(?:^[ \t]*(?://|#)[ \t]*(?:(?:const|let|var|return|await|import|export|function|class|if|for|while|def|from|elif|try|except|func|public|private)\b[^\n]*|[\w.$\[\]]+\s*(?:\([^\n]*[;{(),:]|=[^=\n][^\n]*)|\}[^\n]*)[ \t]*\n){3,}' "${X[@]}" .
say '5b env keys nothing reads'
rg -o --no-filename --hidden --pcre2 '^(?:#[ \t]*)?\K[A-Z][A-Z0-9_]*(?==)' -g '**/.env.example' -g '**/.env.sample' -g '!**/node_modules/**' . | sort -u | while IFS= read -r k; do rg -q -w -F "$k" "${X[@]}" . || echo "unreferenced env key: $k"; done   # a commented `# KEY=` is an optional key, still a key

# 1c, 4b: names nothing else holds; on/off keys with one value everywhere.
if command -v python3 >/dev/null 2>&1; then python3 -B "$HERE/dead-names.py" . "$ENTRY"; else echo "NOT-RUN: 1c and 4b (python3 is not installed)"; fi
say '1d candidates of group 1, by name (first 60)'
unnamed | cut -d' ' -f2- | sort | head -60

exec 2>&3
if [ -s "$W/err" ]; then echo; echo "== FAILED searches: these groups are blocked, never clean"; sort -u "$W/err" | head -20; exit 1; fi
exit 0
