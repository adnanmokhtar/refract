#!/usr/bin/env bash
# algorithm-contract-scan.sh: candidates for broken input contracts (OC, 1-4), biased draws and buckets (RD, 5-7), geodesy (GE, 8-10).
# Usage: algorithm-contract-scan.sh [root] [code-root ...]     Name the production code roots in a monorepo.
# Exit: 0 ran, 1 a group failed (its line says rc=2: blocked, nobody looked), 2 bad root, 3 no ripgrep with PCRE2. Bash 3.2. Read-only.
set -u
rg --pcre2-version >/dev/null 2>&1 || { echo "NOT-RUN: every group (ripgrep with PCRE2 is not installed). Search by hand with the page's class list."; exit 3; }
rg() { command rg --sort path "$@"; }   # stable order, so two runs compare
say() { printf '\n== %s\n' "$1"; }
cd "${1:-.}" || exit 2; [ $# -gt 0 ] && shift
ROOTS=("$@"); [ ${#ROOTS[@]} -eq 0 ] && ROOTS=(.)
RC=0; st() { printf '# %-3s rc=%s\n' "$1" "$2"; [ "$2" != 2 ] || RC=2; }   # rg: 0 hits, 1 none, 2 FAILED
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/dist/**' -g '!**/build/**' -g '!**/.next/**' -g '!**/target/**'
   -g '!**/.venv/**' -g '!**/coverage/**' -g '!**/*.min.*' -g '!**/*.d.ts' -g '!**/*.{md,mdx,lock,map,svg,json,snap,yml,yaml,css,scss,html}')
T=(-g '!**/{test,tests,__tests__,spec,e2e,__mocks__,mocks,fixtures,__fixtures__,testdata,seeds,seeders,migrations,locales,i18n,generated,__generated__,docs}/**'
   -g '!**/*.{spec,test,e2e-spec,stories,fuzz-spec,test-data,fixture,bench}.*' -g '!**/{*_test,*_spec,test_*,conftest}.*' -g '!ai/**')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(//|/\*|\*(\s|/|$)|#(?!\{)|<!--)')
for t in js ts py go java kotlin cs ruby php rust cpp sql; do printf '%-7s %s\n' "$t" "$(rg --files -t "$t" "${X[@]}" "${T[@]}" "${ROOTS[@]}" | wc -l)"; done

say '0. Context: 0a analyzers, property libraries, the PHP version; 0b geo libraries and spatial columns (none, and nothing in 8 to 10: the GE classes are N/A).'
rg -n --no-heading --pcre2 '<artifactId>(?:spotbugs|error_prone_core)[\w-]*</artifactId>|com\.github\.spotbugs|net\.ltgt\.errorprone|honnef\.co/go/tools|"(?:fast-check|@fast-check/\w+|php)"\s*:\s*"[^"]+"|^\s*(?:hypothesis|semgrep)\b[^\n]*\d|\bjqwik\b|\bproptest\b|pgregory\.net/rapid|\bFsCheck\b|\bCsCheck\b' -g 'package.json' -g 'composer.json' -g 'pyproject.toml' -g 'requirements*.txt' -g 'go.mod' -g 'pom.xml' -g 'build.gradle*' -g 'Cargo.toml' -g '*.csproj' -g '!**/node_modules/**' .; st 0a $?
rg -n --no-heading --pcre2 '"(?:@turf/[\w-]+|geolib|geographiclib[\w-]*|leaflet|mapbox-gl|maplibre-gl|@googlemaps/[\w-]+|proj4|h3-js|kdbush|geokdbush)"\s*:|^\s*(?:shapely|geopy|pyproj|geographiclib|geopandas|h3)\b|(?i:\bcreate\s+extension\b[^\n]*\bpostgis\b)|\bgeography\s*\(|\bgeometry\s*\(\s*\w+\s*,\s*\d+|github\.com/(?:golang/geo|paulmach/orb|twpayne/go-geom)|\borg\.locationtech\.jts\b|\bNetTopologySuite\b|\brgeo\b' -g 'package.json' -g 'pyproject.toml' -g 'requirements*.txt' -g 'go.mod' -g 'pom.xml' -g 'build.gradle*' -g 'Gemfile' -g '*.csproj' -g '*.sql' -g '*.prisma' -g '**/migrations/**' -g '!**/node_modules/**' .; st 0b $?

say '1. OC-1: 1a binary search, bisect, groupby, sortedIndex; 1b adjacent dedupe and two-cursor merge.'
rg -n --pcre2 '\bbinarySearch\(|\bbisect\.\w+\(|\bbisect_(?:left|right)\(|\binsort(?:_left|_right)?\(|\bsort\.Search(?:Ints|Strings|Float64s)?\(|\bslices\.BinarySearch(?:Func)?\(|\bsortedIndex\w*\(|\bitertools\.groupby\(|(?<![\w.])groupby\(|\b(?:Collections|Arrays|Array)\.(?:binarySearch|BinarySearch)\(|\.BinarySearch\(|\.binary_search(?:_by(?:_key)?)?\(|\bbsearch\(' "${X[@]}" "${T[@]}" "${ROOTS[@]}" | "${NC[@]}"; st 1a "${PIPESTATUS[0]}"
rg -n --pcre2 '\b(\w+)\[\s*(\w+)\s*\]\s*!==?\s*\1\[\s*\2\s*-\s*1\s*\]|\b(\w+)\[\s*(\w+)\s*-\s*1\s*\]\s*!==?\s*\3\[\s*\4\s*\]|\bwhile\s*\(?\s*\w+\s*<\s*[\w.]+\.(?:length|size\(\)|Count)\s*&&\s*\w+\s*<\s*[\w.]+\.(?:length|size\(\)|Count)' "${X[@]}" "${T[@]}" "${ROOTS[@]}" | "${NC[@]}"; st 1b "${PIPESTATUS[0]}"

say '2. OC-2: sorts that are not stable (Go, .NET, Rust, C++, PHP below 8.0).'
rg -n --pcre2 '\bsort\.(?:Slice|Sort)\(|\bslices\.SortFunc\(|\.sort_unstable(?:_by(?:_key)?)?\(|\bstd::sort\(|\bArray\.Sort\(|\b\w+\.Sort\(\s*(?:\)|\(|delegate\b|\w+\s*=>|new\s|Comparer)|\bu[ak]?sort\(' -t go -t cs -t rust -t cpp -t php "${X[@]}" "${T[@]}" "${ROOTS[@]}" | "${NC[@]}"; st 2 "${PIPESTATUS[0]}"

say '3. OC-3: 3a an index keyed by anything but an id; 3b id-keyed counts (context); 3c sorted containers with a comparator.'
rg -n --pcre2 '\bnew\s+Map\(\s*[\w$.?]+\.map\(\s*\(?\s*(\w+)\s*\)?\s*=>\s*\[\s*\1\.(?!(?:id|uuid|pk|_id|externalId)\b)|\bObject\.fromEntries\(\s*[\w$.?]+\.map\(\s*\(?\s*(\w+)\s*\)?\s*=>\s*\[\s*\2\.(?!(?:id|uuid|pk|_id)\b)|\b_\.keyBy\(|\bkeyBy\(\s*[\w$.]+\s*,\s*["\x27](?!id["\x27])|\bCollectors\.toMap\(|\.associateBy\s*[({]|\.ToDictionary\(|\.index_by\b|\{\s*\w+\.(?!(?:id|pk|uuid)\b)\w+\s*:\s*\w+\s+for\s+\w+\s+in\b' "${X[@]}" "${T[@]}" "${ROOTS[@]}" | "${NC[@]}"; st 3a "${PIPESTATUS[0]}"
rg -c --pcre2 '\bnew\s+Map\(\s*[\w$.?]+\.map\(\s*\(?\s*(\w+)\s*\)?\s*=>\s*\[\s*\1\.(?:id|uuid|pk|_id)\b' "${X[@]}" "${T[@]}" "${ROOTS[@]}"; st 3b $?
rg -n --pcre2 '\bnew\s+(?:TreeSet|TreeMap|ConcurrentSkipListSet|ConcurrentSkipListMap)\s*<[^>\n]*>?\s*\(\s*(?:\(|\w+\s*->|Comparator|\w+::)|\bnew\s+Sorted(?:Set|Dictionary|List)\s*<[^>\n]*>\s*\(\s*(?:new\s|\w)|\bstd::(?:set|map|multiset)<[^>\n]*,\s*\w+\s*>|\bsortedcontainers\b|\bSortedList\(\s*key\s*=' "${X[@]}" "${T[@]}" "${ROOTS[@]}" | "${NC[@]}"; st 3c "${PIPESTATUS[0]}"

say '4. OC-4: hand-written search, sort, heap, LRU, polygon test.'
rg -n --pcre2 '\bwhile\s*\(?\s*(?:lo|low|left|l|start|begin)\s*<=?\s*(?:hi|high|right|r|end)\b|\bclass\s+\w*(?:Heap|PriorityQueue|LRU|LruCache|MinHeap|MaxHeap)\b|\binside\s*=\s*!\s*inside\b|\b(?:function|def|func|fun)\s+(?:quick|merge|heap|insertion|bubble)_?[Ss]ort\b' "${X[@]}" "${T[@]}" "${ROOTS[@]}" | "${NC[@]}"; st 4 "${PIPESTATUS[0]}"

say '5. RD-1: random comparators, random sort keys, ORDER BY random(), hand-written shuffles.'
rg -n --pcre2 '\.sort\(\s*(?:\(\s*\)\s*=>|function\s*\(\s*\)\s*\{\s*return)\s*(?:Math\.random\(\)\s*-\s*0?\.5|0?\.5\s*-\s*Math\.random\(\))|\bsorted\([^\n]*\bkey\s*=\s*lambda[^:\n]*:\s*random\.random\(\)|\.OrderBy\(\s*\w+\s*=>\s*(?:\w+\.Next\(|Guid\.NewGuid\(\))|(?i:\border\s+by\s+(?:random|rand)\(\))|\b(?:function|def|func|fun)\s+\w*[Ss]huffle\w*|\b(?:const|let|var)\s+\w*[Ss]huffle\w*\s*=' "${X[@]}" "${T[@]}" "${ROOTS[@]}" | "${NC[@]}"; st 5 "${PIPESTATUS[0]}"

say '6. RD-2: 6a range, modulo and weight shapes; 6b every random call (a read list).'
rg -n --pcre2 'Math\.round\(\s*Math\.random\(\)\s*\*|Math\.floor\(\s*Math\.random\(\)\s*\*\s*\(\s*[\w.]+\s*-\s*[\w.]+\s*\)\s*\)|\brandomBytes\(\s*\d+\s*\)\s*\[\s*\d+\s*\]\s*%|\b(?:rand|random|mt_rand)\(\)\s*%|\.nextInt\(\)\s*%|\(int\)\s*\(?\s*[\w.]+\.nextDouble\(\)\s*\*|\bnew\s+Random\(\s*\)\s*\.\s*next|\brandom\.randint\(|\bMath\.random\(\)\s*[<>]=?\s*[\w.]*(?i:weight|prob|ratio|rate|chance|percent|share)' "${X[@]}" "${T[@]}" "${ROOTS[@]}" | "${NC[@]}"; st 6a "${PIPESTATUS[0]}"
rg -n --pcre2 '\bMath\.random\(\)|\brandom\.(?:random|choice|choices|uniform|sample)\(|\brand\.(?:Intn|Float64|Perm)\(|\bnew\s+Random\(' "${X[@]}" "${T[@]}" "${ROOTS[@]}" | "${NC[@]}"; st 6b "${PIPESTATUS[0]}"

say '7. RD-3: a bucket from a hash.'
rg -n --pcre2 '\bhashCode\(\)\s*%|\bMath\.abs\(\s*[\w.]+\.hashCode\(\)\s*\)|(?<![\w.])hash\(\s*[\w.]+\s*\)\s*%|\bGetHashCode\(\)\s*%|\bcrc32\([^)\n]*\)\s*%|\b\w*[Hh]ash\w*\s*%\s*(?:\d+|[\w.]*(?:[Bb]uckets?|[Ss]hards?|[Pp]artitions?|[Vv]ariants?|[Cc]ount|len|length|size)\b)' "${X[@]}" "${T[@]}" "${ROOTS[@]}" | "${NC[@]}"; st 7 "${PIPESTATUS[0]}"

say '8. GE-1: 8a Euclid on coordinates, 8b degrees into trig, 8c earth radii, 8d PostGIS distance calls (read the column type).'
rg -n --pcre2 '\b(?:Math|math|np)\.(?:sqrt|hypot)\([^\n]*(?:\b(?:lat|lng|lon|latitude|longitude)\d?\b|\b\w*(?:Lat|Lng|Lon|Latitude|Longitude)\d?\b|\b\w*_(?:lat|lng|lon)\d?\b)|(?:\b(?:lat|lng|lon)\d?\b|\b\w*(?:Lat|Lng|Lon)\d?\b)\s*\)?\s*\*\*\s*2|\bMath\.pow\(\s*\(?\s*[\w.]*(?:lat|lng|lon|Lat|Lng|Lon)\d?\b' "${X[@]}" "${T[@]}" "${ROOTS[@]}" | "${NC[@]}"; st 8a "${PIPESTATUS[0]}"
rg -n --pcre2 '\b(?:Math|math|np)\.(?:sin|cos|tan|atan2|asin|acos)\(\s*[^)\n]*(?:\b(?:lat|lng|lon|latitude|longitude)\d?\b|\b\w*(?:Lat|Lng|Lon|Latitude|Longitude)\d?\b|\b\w*_(?:lat|lng|lon)\d?\b)' "${X[@]}" "${T[@]}" "${ROOTS[@]}" | rg -v --pcre2 '(?i)pi\s*/\s*180|radians|torad|deg2rad|deg_to_rad|\brad\b|\w+Rad\b' | "${NC[@]}"; st 8b "${PIPESTATUS[0]}"
rg -n --pcre2 '\b(?:6371(?:\.0+)?|6371008\.8|6371000|6378137|6378\.137|3958\.8|3959)\b|\b(?:EARTH_RADIUS\w*|earthRadius\w*|R_EARTH)\b' "${X[@]}" "${T[@]}" "${ROOTS[@]}" | "${NC[@]}"; st 8c "${PIPESTATUS[0]}"
rg -n --pcre2 '(?i)\bST_(?:Distance|DWithin|Buffer|Length|Area|Intersects)\s*\(|\bST_SetSRID\s*\(\s*ST_(?:MakePoint|Point)\b' "${X[@]}" -g '!**/{test,tests,__tests__,spec,e2e}/**' "${ROOTS[@]}" | "${NC[@]}"; st 8d "${PIPESTATUS[0]}"

say '9. GE-2: latitude first into a longitude-first API.'
rg -n --pcre2 '(?i)\bST_(?:MakePoint|Point)\(\s*[\w.$\{]*\blat|\bcoordinates\s*:\s*\[\s*[\w.]*\b(?:lat|latitude)\w*|\[\s*[\w.]*\b(?:lat|latitude)\w*\s*,\s*[\w.]*\b(?:lng|lon|longitude)\w*\s*\]' "${X[@]}" "${T[@]}" "${ROOTS[@]}" | "${NC[@]}"; st 9 "${PIPESTATUS[0]}"

say '10. GE-3: longitude ranges, box corners, bearing arithmetic.'
rg -n --pcre2 '(?:\b\w*(?:lng|lon|Lng|Lon|longitude|Longitude)\w*)\s*>=?\s*[\w.]*(?i:min|west|left|sw)\w*[^\n]{0,80}(?:&&|\band\b)[^\n]{0,80}(?:lng|lon|Lng|Lon|longitude)\w*\s*<=?|(?i)\b(?:lng|lon|longitude)\w*\s+between\b|\bbearing\w*\s*[-+]=' "${X[@]}" "${T[@]}" "${ROOTS[@]}" | "${NC[@]}"; st 10 "${PIPESTATUS[0]}"
echo "# exit $RC"; [ "$RC" -eq 0 ]
