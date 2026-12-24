#!/usr/bin/env bash
# numeric-stability-scan.sh: the numeric gate (G), then candidates for float error (NS, 1-5) and sketches (SL, 6-7).
# Usage: numeric-stability-scan.sh [root] [code-root ...]     Env: RUN=<run folder outside the repo>
# Exit: 0 ran, 1 a group failed (its line says rc=2: blocked, nobody looked), 2 bad root, 3 no ripgrep with PCRE2. Bash 3.2. Writes only under $RUN.
set -u
rg --pcre2-version >/dev/null 2>&1 || { echo "NOT-RUN: every group (ripgrep with PCRE2 is not installed). Search by hand with the page's class list."; exit 3; }
rg() { command rg --sort path "$@"; }   # stable order, so two runs compare
say() { printf '\n== %s\n' "$1"; }
RUN="${RUN:-$(mktemp -d "${TMPDIR:-/tmp}/algorithms.XXXXXX")}"; mkdir -p "$RUN"; RUN="$(cd "$RUN" && pwd)"; echo "RUN=$RUN"
cd "${1:-.}" || exit 2; [ $# -gt 0 ] && shift
ROOTS=("$@"); [ ${#ROOTS[@]} -eq 0 ] && ROOTS=(.)
RC=0
st() { printf '# %-3s rc=%s\n' "$1" "$2"; [ "$2" != 2 ] || RC=2; }   # rg: 0 hits, 1 none, 2 FAILED
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/dist/**' -g '!**/build/**' -g '!**/.next/**' -g '!**/target/**'
   -g '!**/.venv/**' -g '!**/coverage/**' -g '!**/*.min.*' -g '!**/*.d.ts' -g '!**/*.{md,mdx,lock,map,svg,json,snap,yml,yaml,css,scss,html,ipynb}')
T=(-g '!**/{test,tests,__tests__,spec,e2e,__mocks__,mocks,fixtures,__fixtures__,testdata,seeds,seeders,migrations,locales,i18n,generated,__generated__,docs}/**'
   -g '!**/*.{spec,test,e2e-spec,stories,fuzz-spec,test-data,fixture,bench}.*' -g '!**/{*_test,*_spec,test_*,conftest}.*' -g '!ai/**')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(//|/\*|\*(\s|/|$)|#(?!\{)|<!--)')

say 'G. The gate: G1 numeric libraries in manifests, G2 files that import one or call a numeric function. Both 0: groups 1 to 4 are N/A (no numeric code: gate 0).'
rg -n --no-heading --pcre2 '^\s*["\x27]?(?:numpy|scipy|pandas|polars|statsmodels|scikit-learn|torch|jax|jaxlib|tensorflow|numba|mpmath)\b|"(?:mathjs|simple-statistics|ml-matrix|@tensorflow/tfjs[\w-]*|ndarray)"\s*:|gonum\.org/v1/gonum|\bcommons-math3?\b|\b(?:ndarray|nalgebra|statrs)\s*=|MathNet\.Numerics|\bnumo-narray\b' -g 'package.json' -g 'pyproject.toml' -g 'requirements*.txt' -g 'setup.py' -g 'setup.cfg' -g 'environment.yml' -g 'go.mod' -g 'pom.xml' -g 'build.gradle*' -g 'Cargo.toml' -g '*.csproj' -g 'Gemfile' -g '!**/node_modules/**' .; st G1 $?
rg -l --pcre2 '^\s*(?:import|from)\s+(?:numpy|scipy|pandas|polars|statsmodels|sklearn|torch|jax|numba|mpmath|statistics)\b|(?:require\(\s*|from\s+)["\x27](?:mathjs|simple-statistics|ml-matrix|@tensorflow/tfjs[\w-]*)["\x27]|"gonum\.org/v1/gonum/\w+"|\bimport\s+org\.apache\.commons\.math3?\.|\busing\s+MathNet\.Numerics\b|\buse\s+(?:ndarray|nalgebra|statrs)\b|\b(?:np|numpy|scipy|jnp|torch)\.(?:linalg|var|std|cov|exp|log|prod)\b|\b(?:pvariance|pstdev|stdev|logsumexp|log_softmax|cholesky|lstsq|standardDeviation)\s*\(|\bsoftmax\s*\(|\b(?:variance|stddev|covariance)\s*\(\s*[\w.]+\s*\)' "${X[@]}" "${T[@]}" "${ROOTS[@]}" > "$RUN/num.txt"; st G2 $?
NUM=(); while IFS= read -r f; do NUM+=("$f"); done < "$RUN/num.txt"
printf 'gate: G1 manifest lines above · G2 %s numeric files (%s)\n' "${#NUM[@]}" "$RUN/num.txt"; [ "${#NUM[@]}" -gt 0 ] || echo '# 1 to 4: N/A (no numeric code: gate 0): the searches below read /dev/null only'

say '1 to 4, on the G2 files only. 1a running +=, 1b float32 or float16, 1c Python sum() of a generator, 1d JS reduce sum; 2 cancellation; 3 exp, products, factorials; 4 inverses, normal equations, loops on an error; 4b files with cond, lstsq or an iteration bound (context).'
rg -H -n -U --pcre2 '^[ \t]*+for\b[^\n]*\n(?:[^\n]*\n){0,6}?[^\n]*?\K\b[\w.\[\]]+\s*\+=\s*(?!1\b|\d+\s*$)[\w.(\[]' ${NUM[@]+"${NUM[@]}"} /dev/null | "${NC[@]}"; st 1a "${PIPESTATUS[0]}"
rg -H -n --pcre2 '\bnp\.float(?:16|32)\b|\bdtype\s*=\s*["\x27]?(?:np\.|torch\.)?(?:float16|float32|half|bfloat16)\b|\bFloat32Array\b|\btorch\.(?:float16|half|bfloat16)\b|\bf32\b' ${NUM[@]+"${NUM[@]}"} /dev/null | "${NC[@]}"; st 1b "${PIPESTATUS[0]}"
rg -H -n --pcre2 '(?<![\w.])sum\(\s*[^)\n]*\bfor\b|\bfunctools\.reduce\(\s*(?:operator\.add|lambda\s+\w+\s*,\s*\w+\s*:\s*\w+\s*\+)' ${NUM[@]+"${NUM[@]}"} /dev/null | "${NC[@]}"; st 1c "${PIPESTATUS[0]}"
rg -H -n --pcre2 '\.reduce\(\s*\(\s*(\w+)\s*,\s*(\w+)\s*\)\s*=>\s*\1\s*\+\s*\2\b' ${NUM[@]+"${NUM[@]}"} /dev/null | "${NC[@]}"; st 1d "${PIPESTATUS[0]}"
rg -H -n --pcre2 '\b\w*(?:sumsq|sum_sq|sumSq|sumOfSquares|sum_of_squares|sumSquares)\w*\b|\*\*\s*2\s*\)\s*/\s*(?:n\b|len\()|\b1(?:\.0)?\s*-\s*(?:Math|np|math)\.cos\(|\b(?:Math|np|math)\.exp\([^)\n]*\)\s*-\s*1(?:\.0)?\b|\b(?:Math|np|math)\.log\(\s*1(?:\.0)?\s*\+|\bsqrt\(\s*\w+\s*\*\s*\w+\s*-\s*4|\b\w+\s*\*\*\s*2\s*-\s*4\s*\*' ${NUM[@]+"${NUM[@]}"} /dev/null | "${NC[@]}"; st 2 "${PIPESTATUS[0]}"
rg -H -n --pcre2 '\b(?:Math|np|math|torch|jnp)\.exp\(|\b(?:np|math|torch)\.prod\(|\.prod\(\s*\)|\breduce\([^\n]*\*|\bfactorial\(' ${NUM[@]+"${NUM[@]}"} /dev/null | "${NC[@]}"; st 3 "${PIPESTATUS[0]}"
rg -H -n --pcre2 '\blinalg\.inv\(|\.inverse\(\)|\binv\(\s*\w+\.T\b|\.T\s*@\s*\w+\s*\)|\bsolve\(\s*\w+\.T\s*@|\bwhile\s*\(?\s*(?:abs\()?[\w.]*(?:err|error|delta|diff|residual|change)\w*\)?\s*>' ${NUM[@]+"${NUM[@]}"} /dev/null | "${NC[@]}"; st 4 "${PIPESTATUS[0]}"
rg -H -l --pcre2 '\bcond\(|\blstsq\(|\bmax_?iter\w*\b|\bmaxiter\b|\bmax_iterations\b' ${NUM[@]+"${NUM[@]}"} /dev/null; st 4b $?

say '5. NS-5: fast-math flags in builds and decorators.'
rg -n --pcre2 '(?:-ffast-math\b|-Ofast\b|-funsafe-math-optimizations\b|-fassociative-math\b|-ffinite-math-only\b|\bfastmath\s*=\s*(?:True|\{)|/fp:fast\b|<FloatingPointModel>\s*Fast\b)' "${X[@]}" -g '!**/node_modules/**' .; st 5 $?

say '6 and 7. SL-1 and SL-2: sketches, then the decision words in the files that read one.'
rg -n --pcre2 '\bBF\.(?:RESERVE|ADD|MADD|EXISTS|MEXISTS)\b|\bBloomFilter\b|\bbloom-filters\b|\bpybloom\w*|\bpyprobables\b|\bHyperLogLog\b|\bPF(?:ADD|COUNT|MERGE)\b|\bpf(?:add|count|merge)\(|\bCountMinSketch\b|\bCMS\.(?:INITBYDIM|INITBYPROB|INCRBY|QUERY)\b|\bTDigest\b|\bTDIGEST\.\w+|\bt-digest\b|\bCF\.(?:RESERVE|ADD|EXISTS)\b|\bCuckooFilter\b' "${X[@]}" "${T[@]}" "${ROOTS[@]}" | "${NC[@]}"; st 6 "${PIPESTATUS[0]}"
rg -l --pcre2 '\bBF\.(?:ADD|EXISTS|MEXISTS)\b|\bBloomFilter\b|\bHyperLogLog\b|\bPFCOUNT\b|\bpfcount\(|\bCountMinSketch\b|\bCMS\.QUERY\b|\bCF\.EXISTS\b|\bCuckooFilter\b' "${X[@]}" "${T[@]}" "${ROOTS[@]}" > "$RUN/sk.txt"; st 7a $?
SK=(); while IFS= read -r f; do SK+=("$f"); done < "$RUN/sk.txt"
rg -H -n --pcre2 '(?i)\b(?:charge|refund|invoice|bill(?:ing)?|quota|rate.?limit|send|notify|dedupe|already|is_?seen|has_?seen|exists)\b' ${SK[@]+"${SK[@]}"} /dev/null | "${NC[@]}"; st 7b "${PIPESTATUS[0]}"
echo "# exit $RC"; [ "$RC" -eq 0 ]
