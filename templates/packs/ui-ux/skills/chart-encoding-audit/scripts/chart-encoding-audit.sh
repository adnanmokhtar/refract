#!/usr/bin/env bash
# chart-encoding-audit.sh: the search lanes of chart-encoding-audit. Read the hits, not this file.
#
# Usage:  chart-encoding-audit.sh [root]
# Prints: one "== §N" heading per class, then its hits. A heading with nothing under it was searched and is empty;
#         a lane that could not run prints NOT-RUN or BLOCKED. A hit is a candidate, never a finding.
# Exit:   0 ran · 2 bad root or a blocked lane · 3 ripgrep with PCRE2 absent (nothing was searched)
# Needs:  rg built with PCRE2. Shell: bash 3.2 and later.
export LC_ALL=C
exec 2>&1
command -v rg >/dev/null 2>&1 && rg --pcre2-version >/dev/null 2>&1 || { echo "NOT-RUN: every lane (ripgrep with PCRE2 is not installed)"; exit 3; }
cd "${1:-.}" || { echo "NOT-RUN: no such root: $1"; exit 2; }
rg() { command rg "$@"; local rc=$?; [ $rc -gt 1 ] && echo "NOT-RUN: a search in this section failed (rg exit $rc)" >&2; return $rc; }
say() { printf '\n== %s\n' "$1"; }

ROOTS=( $(rg -l --pcre2 '"(?:react|react-dom|vue|svelte|@angular/core|solid-js|preact|astro|lit|react-native)"\s*:' -g '**/package.json' -g '!**/node_modules/**' . | xargs -n1 dirname | sort -u) ); [ ${#ROOTS[@]} -eq 0 ] && ROOTS=(.)
{ [ -f pubspec.yaml ] || [ -d ios ] || [ -d android ]; } && ROOTS+=(.)
X=(-g '!**/node_modules/**' -g '!**/{dist,build,out,.next,.nuxt,.output,.svelte-kit,.angular,coverage,storybook-static,generated,__generated__,Pods,DerivedData}/**'
   -g '!**/{test,tests,__tests__,__mocks__,mocks,e2e,fixtures,__fixtures__,playwright,cypress,scripts,tools}/**' -g '!**/*.{test,spec,stories,story,e2e,cy,mock}.*' -g '!**/*.{test-data,fixture,fixtures}.*'
   -g '!*.{md,mdx,snap,map,lock}' -g '!**/{locales,locale,i18n,translations,docs,vendor}/**' -g '!/ai/**' -g '!**/*.min.*')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(?://|/\*|\*(?:\s|/|$)|\{/\*|<!--)')
LIB='recharts|chart\.js(?:/auto)?|react-chartjs-2|vue-chartjs|ng2-charts|echarts(?:-for-react)?|vue-echarts|ngx-echarts|(?:react-|vue3-|ng-)?apexcharts|@nivo/[\w-]+|@visx/[\w-]+|victory(?:-native)?|highcharts(?:-react-official)?|vega(?:-lite|-embed)?|react-vega|@observablehq/plot|d3(?:-[\w-]+)?|@tremor/react|@mui/x-charts[\w/-]*|ag-charts-[\w-]+|uplot|plotly\.js[\w-]*|react-plotly\.js|layerchart|@unovis/[\w-]+|lightweight-charts|react-native-gifted-charts|react-native-chart-kit'
CFL="$(mktemp "${TMPDIR:-/tmp}/chart-files.XXXXXX")" || { echo "NOT-RUN: every lane (no writable temp folder)"; exit 2; }; trap 'rm -f "$CFL"' EXIT
say '§0a libraries and versions'
# 0a libraries and versions. 0b chart files: library imports, lazy imports, hand-rolled chart files by path (read: a
#    "chart of accounts" screen matches by name). 0c a data ramp in the token layer (§6 asks whether one exists).
rg -n --no-heading --pcre2 '"(?:'"$LIB"')"\s*:' -g '**/package.json' -g '!**/node_modules/**' "${ROOTS[@]}"; rg -n --pcre2 '^\s*(?:fl_chart|syncfusion_flutter_charts|graphic)\s*:' -g 'pubspec.yaml' "${ROOTS[@]}"
say '§0b chart files (a path match may be a chart of accounts: read it)'
{ rg -l --pcre2 'from\s+["\x27](?:'"$LIB"')["\x27/]|require\(["\x27](?:'"$LIB"')["\x27]|package:(?:fl_chart|syncfusion_flutter_charts)/|^import\s+Charts\b|com\.patrykandpatrick\.vico|com\.github\.mikephil\.charting|"\$schema"\s*:\s*"https://vega\.github\.io' -g '*.{js,jsx,ts,tsx,mjs,vue,svelte,astro,dart,swift,kt,json}' "${X[@]}" "${ROOTS[@]}"
  rg -l --pcre2 'import\(\s*["\x27](?:'"$LIB"')["\x27]' -g '*.{js,jsx,ts,tsx,vue,svelte}' "${X[@]}" "${ROOTS[@]}"
  rg --files -g '*.{jsx,tsx,vue,svelte,astro}' "${X[@]}" "${ROOTS[@]}" | rg -i --pcre2 '(?:^|/)(?:charts?|viz|graphs?)/|(?:chart|graph|sparkline|donut|gauge|histogram)[\w.-]*\.(?:tsx|jsx|vue|svelte|astro)$'; } | sort -u > "$CFL"; cat "$CFL"
CF() { tr '\n' '\0' < "$CFL" | xargs -0 -r rg -n --pcre2 "$@" | "${NC[@]}" | rg -v --pcre2 '^[^:]+:\d+:\s*import\b'; }
say '§0c data ramp tokens'
rg -n --pcre2 -e '--(?:chart|data|viz|series)-[\w-]*\s*:' -g '*.{css,scss,ts,js,json}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
say '§1 marks to hold against the question'
# 1. Marks to check against the question: pie, donut, radar, funnel, gauge, 3-D (read each with its surface).
CF '<(?:Pie|PieChart|RadarChart|Radar|RadialBarChart|Funnel|Treemap)\b|\btype\s*:\s*["\x27](?:pie|doughnut|polarArea|radar|funnel|gauge|bar3D|scatter3D)["\x27]|\b(?:ResponsivePie|VictoryPie|PieChart|DonutChart)\b|\boptions3d\b|\bPieChartData\b|\bSectorMark\b'
say '§2 value axis not at zero'
# 2. A value axis that does not start at zero.
CF '\bbeginAtZero\s*:\s*false|\b(?:min|suggestedMin|minY|minValue|yMin)\s*[:=]\s*\{?\s*(?!0\b)-?(?:\d|[\x27"]?data[Mm]in)|\bdomain\s*=\s*\{\s*\[\s*(?!0\s*,)[^,\]]+,|\bscale\s*:\s*true\b|\bzero\s*:\s*false|"zero"\s*:\s*false|\.chartYScale\(\s*domain\s*:|\baxisMinimum\b|\bincludeZero\s*:\s*false'
say '§3 size channel: radius or area?'
# 3. A size channel (read: is the value mapped to radius, or to area?).
CF '<ZAxis\b|\btype\s*:\s*["\x27]bubble["\x27]|\bsymbolSize\s*:|\.attr\(\s*["\x27]r["\x27]|\br\s*[:=]\s*\{?\s*(?:\w+\.)?(?:value|count|size|amount|total)\b|scaleLinear\(\)[^;\n]*\.range\(\[\s*\d+\s*,\s*\d+\s*\]\)|\bBubbleChart\b|\bScatterChart\b'
say '§4 second value axis'
# 4. Two value axes.
CF '\byAxisId\s*=\s*\{?["\x27]?(?!left\b|0\b)\w+|\by1\s*:\s*\{|\bposition\s*:\s*["\x27]right["\x27]|\b[yY][aA]xis\s*:\s*\[\s*\{[^\]]*\}\s*,\s*\{|"resolve"\s*:\s*\{\s*"scale"\s*:\s*\{\s*"y"\s*:\s*"independent"|\bopposite\s*:\s*true|\brightAxis\b|\baxisRight\b'
say '§5 missing data drawn as data'
# 5. Missing data drawn as data: gap bridging, and nulls coerced to zero in the transform. 5b: the model and view-model
#    files that feed the charts (the chart file's feature, two directories up, past components/pages/views): a division
#    whose empty-denominator branch is 0 (`d > 0 ? n / d : 0`, `n / d || 0`). Read whether the value reaches a series.
CF '\bconnectNulls\b(?!\s*=\s*\{\s*false)|\bspanGaps\s*:\s*(?:true|\d)|\bconnectNulls\s*:\s*true|\?\?\s*0\b|\|\|\s*0\b|\bfillna\(0\)|Number\([^)]*\)\s*\|\|\s*0'
say '§5b a zero denominator returned as 0 in the files that feed the charts'
grep -v -E '/shared/|/ui/|/design-system/' "$CFL" | while IFS= read -r f; do d=$(dirname "$(dirname "$f")"); case "$d" in */components|*/pages|*/views) d=$(dirname "$d") ;; esac; echo "$d"; done | sort -u | tr '\n' '\0' | xargs -0 -r rg -n --pcre2 '\?\s*[^:;?\n]*\w\s*/\s*[\w(][^:;?\n]*:\s*0\b(?![.\w])|/\s*[\w.]+\s*\)?\s*(?:\|\||\?\?)\s*0\b(?![.\w])' -g '*.{ts,js,mjs}' -g '!*.d.ts' "${X[@]}" | "${NC[@]}"
say '§6 series colour set at the call site'
# 6. Series colour chosen at the call site: literal hexes, palette arrays, a hex picked per point by a ternary (also
#    inside a `.map` callback: up/down, hit/miss), semantic red/green on series.
CF '(?:fill|stroke|color|colors|backgroundColor|borderColor)\s*[:=]\s*\{?\s*\[?\s*["\x27]#[0-9a-fA-F]{3,8}["\x27]|\?\s*["\x27]#[0-9a-fA-F]{3,8}["\x27]\s*:\s*["\x27]#[0-9a-fA-F]{3,8}["\x27]|\b(?:COLORS|PALETTE|SERIES_COLORS|CHART_COLORS)\w*\s*[:=]|\bcolors\s*:\s*\[|\b(?:red|green|success|danger|destructive)\b[^\n]*\b(?:fill|stroke|color)\b'
say '§7 chart file with no unit, label or formatter'
# 7. Chart files with no unit, value label or tick formatter anywhere (read: axis titles, legend order, hover-only values).
tr '\n' '\0' < "$CFL" | xargs -0 -r rg --files-without-match --pcre2 '\btickFormatter\b|\bvalueFormatter\b|\bformat\w*\s*=|\bunit\s*=|\blabel\s*=\s*\{|\baxisLabel\b|\btitle\s*:\s*\{|\bformatter\s*[:=]|<LabelList\b|\bdataLabels\b|\bticks\s*:\s*\{[^}]*callback'
say '§8 declared plot shapes'
# 8. Sort and aspect (read): declared plot shapes to compare across comparable charts.
CF '<ResponsiveContainer\b[^>]*\b(?:aspect|height)\s*=|\baspectRatio\s*:|\bmaintainAspectRatio\s*:'
exit 0
