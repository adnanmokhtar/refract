#!/usr/bin/env bash
# complexity-scan.sh: candidates for super-linear work (CX, groups 1-6), recursion depth, cycles and stalled loops (RC, groups 7-10).
# Usage: complexity-scan.sh [root] [code-root ...]     Name the production code roots in a monorepo; config and migrations are read from root.
# Env: RUN=<run folder outside the repo> (sites.tsv, rec.tsv go there); ALGO_SITES=<path of algo-sites.py>, default: beside this script.
# Exit: 0 ran, 1 a group failed (its line says rc=2: blocked, nobody looked), 2 bad root, 3 no ripgrep with PCRE2. Bash 3.2. Writes only under $RUN.
set -u
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
HERE="$(cd "$(dirname "$0")" && pwd)"
rg --pcre2-version >/dev/null 2>&1 || { echo "NOT-RUN: every group (ripgrep with PCRE2 is not installed). Search by hand with the page's class list."; exit 3; }
rg() { command rg --sort path "$@"; }   # stable order, so two runs compare
say() { printf '\n== %s\n' "$1"; }
RUN="${RUN:-$(mktemp -d "${TMPDIR:-/tmp}/algorithms.XXXXXX")}"; mkdir -p "$RUN"; RUN="$(cd "$RUN" && pwd)"; echo "RUN=$RUN"
cd "${1:-.}" || exit 2; [ $# -gt 0 ] && shift
ROOTS=("$@"); [ ${#ROOTS[@]} -eq 0 ] && ROOTS=(.)
SITES="${ALGO_SITES:-$HERE/algo-sites.py}"
RC=0
st() { printf '# %-3s rc=%s\n' "$1" "$2"; [ "$2" != 2 ] || RC=2; }   # rg: 0 hits, 1 none, 2 FAILED (never "zero hits")
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/dist/**' -g '!**/build/**' -g '!**/.next/**' -g '!**/target/**'
   -g '!**/.venv/**' -g '!**/coverage/**' -g '!**/*.min.*' -g '!**/*.d.ts' -g '!**/*.{md,mdx,lock,map,svg,json,snap,yml,yaml,css,scss,html}')
T=(-g '!**/{test,tests,__tests__,spec,e2e,__mocks__,mocks,fixtures,__fixtures__,testdata,seeds,seeders,migrations,locales,i18n,generated,__generated__,docs}/**'
   -g '!**/*.{spec,test,e2e-spec,stories,fuzz-spec,test-data,fixture,bench}.*' -g '!**/{*_test,*_spec,test_*,conftest}.*' -g '!ai/**')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(//|/\*|\*(\s|/|$)|#(?!\{)|<!--)')
for t in js ts py go java kotlin cs ruby php rust; do printf '%-7s %s\n' "$t" "$(rg --files -t "$t" "${X[@]}" "${T[@]}" "${ROOTS[@]}" | wc -l)"; done

say '0. Context: 0a analyzer versions, 0b body-size, parser-depth and stack settings (they bound a recursion).'
rg -n --no-heading --pcre2 '"(?:@biomejs/biome|oxlint|eslint-plugin-unicorn|eslint)"\s*:\s*"[^"]+"|^\s*(?:ruff|staticcheck)\b[^\n]*\d|honnef\.co/go/tools\s+v|<artifactId>(?:spotbugs|pmd)[\w-]*</artifactId>|\brubocop-performance\b|com\.github\.spotbugs|\bpmd\b[^\n]*version' -g 'package.json' -g 'pyproject.toml' -g 'requirements*.txt' -g 'go.mod' -g 'pom.xml' -g 'build.gradle*' -g 'Gemfile' -g '!**/node_modules/**' .; st 0a $?
rg -n --no-heading --pcre2 '\bbodyLimit\s*:|\b(?:express|bodyParser)\.(?:json|urlencoded)\(\s*\{[^}\n]*\blimit\b|\bclient_max_body_size\b|\bDATA_UPLOAD_MAX_MEMORY_SIZE\b|\bsys\.setrecursionlimit\(|-Xss\d|--stack-size\b|\b(?:maxDepth|max_depth|depthLimit)\s*[:=]' "${X[@]}" "${T[@]}" . | "${NC[@]}"; st 0b "${PIPESTATUS[0]}"

say '1. CX-1 and CX-5 in Go (1a), JVM (1b), .NET (1c), Ruby (1d, 1e), PHP (1f), Rust (1g): a lookup within 6 lines of a loop head. 1h: lodash *With helpers. JS, TS and Python: the tables at the end.'
rg -n -U --pcre2 '^[ \t]*+for\b[^\n]*\{[ \t]*\n(?:[^\n]*\n){0,6}?[^\n]*?\K\bslices\.(?:Contains|ContainsFunc|Index|IndexFunc)\(' -t go "${X[@]}" "${T[@]}" "${ROOTS[@]}" | "${NC[@]}"; st 1a "${PIPESTATUS[0]}"
rg -n -U --pcre2 '^[ \t]*+(?:for\s*\([^\n]*[:)]|[\w.]+\.forEach\s*[({]|while\s*\()[^\n]*\n(?:[^\n]*\n){0,6}?[^\n]*?\K(?:\b(?!this\b)[\w.]+\.(?:contains|indexOf|lastIndexOf)\(|\.stream\(\)\.(?:anyMatch|noneMatch|filter)\()' -t java -t kotlin "${X[@]}" "${T[@]}" "${ROOTS[@]}" | "${NC[@]}"; st 1b "${PIPESTATUS[0]}"
rg -n -U --pcre2 '^[ \t]*+(?:foreach|for)\s*\([^\n]*\n(?:[^\n]*\n){0,6}?[^\n]*?\K\b[\w.]+\.(?:Contains|IndexOf|Any|First|FirstOrDefault|Where)\(' -t cs "${X[@]}" "${T[@]}" "${ROOTS[@]}" | "${NC[@]}"; st 1c "${PIPESTATUS[0]}"
rg -n -U --pcre2 '^[ \t]*+[^\n]*\.(?:each|each_with_index|each_with_object|map|flat_map|select|reject|filter_map|sum|count)\b[^\n]*\|[^|\n]+\|[ \t]*\n(?:[^\n]*\n){0,6}?[^\n]*?\K\b[\w.@]+\.(?:include\?|index|find|detect|any\?)' -t ruby "${X[@]}" "${T[@]}" "${ROOTS[@]}" | "${NC[@]}"; st 1d "${PIPESTATUS[0]}"
rg -n --pcre2 '\.(?:each|map|select|reject|count|any\?|all\?|find|detect)\s*\{\s*\|\w+\|[^\n}]*\b[\w.@]+\.(?:include\?|index|find|detect)\b' -t ruby "${X[@]}" "${T[@]}" "${ROOTS[@]}" | "${NC[@]}"; st 1e "${PIPESTATUS[0]}"
rg -n -U --pcre2 '^[ \t]*+foreach\s*\([^\n]*\n(?:[^\n]*\n){0,6}?[^\n]*?\K\b(?:in_array|array_search)\(|\barray_(?:filter|map)\([^\n]*\bin_array\(' -t php "${X[@]}" "${T[@]}" "${ROOTS[@]}" | "${NC[@]}"; st 1f "${PIPESTATUS[0]}"
rg -n -U --pcre2 '^[ \t]*+for\s+\w+\s+in\b[^\n]*\n(?:[^\n]*\n){0,6}?[^\n]*?\K\.(?:contains|iter\(\)\.(?:any|position|find))\(' -t rust "${X[@]}" "${T[@]}" "${ROOTS[@]}" | "${NC[@]}"; st 1g "${PIPESTATUS[0]}"
rg -n --pcre2 '\b_\.(?:differenceWith|intersectionWith|uniqWith|unionWith|xorWith|pullAllWith)\(|\bfrom\s+["\x27]lodash/(?:differenceWith|intersectionWith|uniqWith)["\x27]' -t js -t ts "${X[@]}" "${T[@]}" "${ROOTS[@]}" | "${NC[@]}"; st 1h "${PIPESTATUS[0]}"

say '2. CX-2: 2a JS reduce with spread or concat, 2b Python sum(..., []), 2c string append in a loop, 2d Ruby inject, 2e Kotlin fold.'
rg -n --pcre2 '\.reduce(?:Right)?\(\s*(?:async\s*)?\(\s*(\w+)\b[^)\n]*\)\s*(?::[^=\n]+)?=>[^\n]*?(?:\{\s*\.\.\.\1\b|\[\s*\.\.\.\1\b|(?<![\w$.])\1\s*\.\s*concat\(|Object\.assign\(\s*\{\s*\}\s*,\s*\1\b)' -t js -t ts "${X[@]}" "${T[@]}" "${ROOTS[@]}" | "${NC[@]}"; st 2a "${PIPESTATUS[0]}"
rg -n --pcre2 '\bsum\([^\n]*,\s*(?:start\s*=\s*)?\[\]\s*\)|\breduce\(\s*(?:operator\.)?(?:add|concat|iadd)\b' -t py "${X[@]}" "${T[@]}" "${ROOTS[@]}" | "${NC[@]}"; st 2b "${PIPESTATUS[0]}"
rg -n -U --pcre2 '^[ \t]*+(?:for|foreach|while)\b[^\n]*\n(?:[^\n]*\n){0,6}?[^\n]*?\K(?:\b(\w+)\s*=\s*\1\s*\+\s*(?:"|\$")|\b\w+\s*\+=\s*(?:"|\$"|fmt\.Sprint|String\.format\())' -t java -t kotlin -t cs -t go "${X[@]}" "${T[@]}" "${ROOTS[@]}" | "${NC[@]}"; st 2c "${PIPESTATUS[0]}"
rg -n --pcre2 '\.(?:inject|reduce)\b[^\n]*\|\s*(\w+)\s*,[^\n]*\|[^\n]*?(?:\b\1\s*\+\s*\[|\b\1\.merge\()' -t ruby "${X[@]}" "${T[@]}" "${ROOTS[@]}" | "${NC[@]}"; st 2d "${PIPESTATUS[0]}"
rg -n --pcre2 '\.fold\([^\n]*\{\s*(\w+)\s*,[^\n]*->\s*\1\s*\+\s' -t kotlin "${X[@]}" "${T[@]}" "${ROOTS[@]}" | "${NC[@]}"; st 2e "${PIPESTATUS[0]}"

say '3. CX-3: remove or insert at the front (JVM, .NET, Go, PHP, Ruby).'
rg -n --pcre2 '\.remove\(\s*0\s*\)|\.add\(\s*0\s*,|\.RemoveAt\(\s*0\s*\)|\.Insert\(\s*0\s*,|\bappend\(\s*\[\][\w.*]+\{[^}\n]*\}\s*,\s*[\w.]+\.\.\.\s*\)|\barray_(?:shift|unshift)\(|\.(?:shift|unshift)\b' -t java -t kotlin -t cs -t go -t php -t ruby "${X[@]}" "${T[@]}" "${ROOTS[@]}" | "${NC[@]}"; st 3 "${PIPESTATUS[0]}"

say '4. CX-4: a compile, formatter or sort within 8 lines of a loop head (JVM, .NET, Go, Rust).'
rg -n -U --pcre2 '^[ \t]*+(?:for|foreach|while)\b[^\n]*\n(?:[^\n]*\n){0,8}?[^\n]*?\K(?:\bPattern\.compile\(|\.matches\(\s*"|\.replaceAll\(\s*"|\bregexp\.(?:MustCompile|Compile|MatchString)\(|\bRegex::new\(|\bnew\s+Regex\(|\bDateTimeFormatter\.ofPattern\(|\bnew\s+SimpleDateFormat\(|\b(?:Collections\.sort|Arrays\.sort|slices\.Sort|sort\.(?:Slice|Strings|Ints))\(|\.(?:OrderBy|OrderByDescending)\()' -t java -t kotlin -t cs -t go -t rust "${X[@]}" "${T[@]}" "${ROOTS[@]}" | "${NC[@]}"; st 4 "${PIPESTATUS[0]}"

say '5. CX-5: an inner loop close to its outer one, then an equality (Go, JVM, .NET, PHP, Rust).'
rg -n -U --pcre2 '^([ \t]*+)(?:for|foreach)\b[^\n]*\n(?:\1[ \t]+[^\n]*\n){0,4}?\1[ \t]++(?:for|foreach)\b[^\n]*\n(?:[^\n]*\n){0,6}?[^\n]*?\K\b\w+\.\w+\s*(?:==|\.equals\()\s*\w+\.\w+' -t go -t java -t kotlin -t cs -t php -t rust "${X[@]}" "${T[@]}" "${ROOTS[@]}" | "${NC[@]}"; st 5 "${PIPESTATUS[0]}"

say '6. CX-6: combination, product and permutation generators, every stack.'
rg -n --pcre2 '\bitertools\.(?:product|permutations|combinations(?:_with_replacement)?)\(|\b(?:function\s*\*?\s*|def\s+|func\s+|fun\s+)\w*(?:[Cc]ombinations|[Cc]artesian\w*|[Pp]ermutations|[Pp]ower[Ss]et|power_set|[Ss]ubsets|[Aa]ll[Pp]airs|all_pairs)\b|\b(?:const|let|var)\s+\w*(?:[Cc]ombinations|[Cc]artesian\w*|[Pp]ermutations|[Pp]ower[Ss]et|[Ss]ubsets|[Aa]ll[Pp]airs)\s*(?::[^=\n]+)?=\s*(?:async\s*)?(?:\(|function\b|\w+\s*=>)|\b(?:Sets|Lists)\.cartesianProduct\(|\bSets\.powerSet\(|\bR\.xprod\(' "${X[@]}" "${T[@]}" "${ROOTS[@]}" | "${NC[@]}"; st 6 "${PIPESTATUS[0]}"

say '7 to 10. RC: 7a and 7c recursive CTEs (code, migrations), 7b their depth or CYCLE guard, 8 self-referencing parent keys, 9 self-calls and 10 unconditioned loops in the stacks the tables do not parse.'
rg -n --pcre2 '(?i)\bwith\s+recursive\b' "${X[@]}" -g '!**/node_modules/**' "${ROOTS[@]}"; st 7a $?
rg -n --pcre2 '(?i)\bwith\s+recursive\b' -g '**/{migrations,migration,db/migrate,alembic/versions,sql}/**' -g '!**/node_modules/**' .; st 7c $?   # views and functions in migrations: outside ROOTS
rg -n --pcre2 '(?i)\bCYCLE\s+\w+(?:\s*,\s*\w+)*\s+SET\b|\b(?:depth|level|lvl)\s*<=?\s*\d+' "${X[@]}" "${T[@]}" "${ROOTS[@]}" | "${NC[@]}"; st 7b "${PIPESTATUS[0]}"
rg -n --pcre2 '(?i)\bparent_?id\b[^\n]{0,120}\b(?:references|@ManyToOne|ForeignKey|belongs_to|foreignKey|@relation)\b|\b(?:references|@ManyToOne|ForeignKey|belongs_to)\b[^\n]{0,120}\bparent_?id\b' "${X[@]}" -g '!**/{test,tests,__tests__,spec,e2e}/**' -g '!**/*.{spec,test}.*' . | "${NC[@]}"; st 8 "${PIPESTATUS[0]}"
rg -n -U --pcre2 '^[ \t]*func\s+(?:\([^)\n]*\)\s*)?(\w+)\s*\([^\n]*\{[ \t]*\n(?:(?!func\b)[^\n]*\n){0,40}?[^\n]*?\K(?<![\w.])\1\(' -t go "${X[@]}" "${T[@]}" "${ROOTS[@]}" | "${NC[@]}"; st 9a "${PIPESTATUS[0]}"
rg -n -U --pcre2 '^[ \t]*(?:(?:public|private|protected|internal|static|final|override|suspend|open|async|virtual)\s+)+(?:fun\s+)?[\w<>\[\],.? ]*?\b(\w+)\s*\([^\n;]*\)[^\n;=]*\{?[ \t]*\n(?:(?![ \t]*(?:(?:public|private|protected|internal|static|override|fun)\s))[^\n]*\n){0,40}?[^\n]*?\K(?<![\w.])(?:this\.)?\1\(' -t java -t kotlin -t cs "${X[@]}" "${T[@]}" "${ROOTS[@]}" | "${NC[@]}"; st 9b "${PIPESTATUS[0]}"
rg -n -U --pcre2 '^[ \t]*(?:def\s+(?:self\.)?(\w+[?!]?)|(?:public\s+|private\s+|protected\s+|static\s+)*function\s+(\w+))\b[^\n]*\n(?:(?![ \t]*(?:def\s|(?:(?:public|private|protected|static)\s+)*function\s))[^\n]*\n){0,40}?[^\n]*?\K(?:(?<![\w.:>$])\1\(|\$this->\2\(|(?<![\w>$])\2\()' -t ruby -t php "${X[@]}" "${T[@]}" "${ROOTS[@]}" | "${NC[@]}"; st 9c "${PIPESTATUS[0]}"
rg -n --pcre2 '^\s*for\s*\{\s*$|\bwhile\s*\(\s*(?:true|1)\s*\)|^\s*loop\s*\{|\bloop\s+do\b|\buntil\s+false\b|\bdo\s*\{' -t go -t java -t kotlin -t cs -t rust -t ruby -t php "${X[@]}" "${T[@]}" "${ROOTS[@]}" | "${NC[@]}"; st 10 "${PIPESTATUS[0]}"

say 'Tables for JS, TS and Python (algo-sites.py): open CX rows (uncapped, over-budget), then open RC rows. Exit 2 = blocked.'
R="$(IFS=,; echo "${ROOTS[*]}")"
python3 -I -B "$SITES" --repo=. --roots="$R" --tsv --out="$RUN/sites.tsv"; st py1 $?
python3 -I -B "$SITES" --repo=. --roots="$R" --recursion --tsv --out="$RUN/rec.tsv"; st py2 $?
awk -F'\t' 'NR>1 && ($13=="uncapped" || $13=="over-budget")' "$RUN/sites.tsv" | sort -t$'\t' -k13,13r -k11,11nr | head -40
awk -F'\t' 'NR>1 && $10 ~ /^(RC-[123]\?|no-exit|read)$/' "$RUN/rec.tsv"
echo "# tables: $RUN/sites.tsv $RUN/rec.tsv"; echo "# exit $RC"; [ "$RC" -eq 0 ]
