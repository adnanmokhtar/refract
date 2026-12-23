#!/usr/bin/env bash
# candidate-pricing.sh: the places this skill's page asks you to read. Every line printed is a candidate, not a finding.
# Usage: candidate-pricing.sh [root]    RUN=<folder outside the repository> keeps the tables · DIRS="a b" searches only those folders
# Output: "== §<n> <what>" and its lines. Nothing under a header: searched and empty. Exit: 0 all ran, 3 something printed NOT-RUN, 2 bad root.
HERE="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; LIB="$HERE/../../unit-cost-probe/scripts"
[ -f "$LIB/cost-lib.sh" ] || { echo 'NOT-RUN (the unit-cost-probe skill is not installed beside this one): search by hand with the words on the page'; exit 3; }
. "$LIB/cost-lib.sh" candidate-pricing "${1:-.}"
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/{dist,build,out,coverage,.venv}/**' -g '!**/{test,tests,fixtures,__fixtures__,testdata}/**'
   -g '!**/{locales,i18n,translations}/**' -g '!**/{.git,.claude}/**' -g '!**/CHANGELOG.md')   # ai/runbooks, ADRs and docs ARE read
# 0 the rows to price: same-day reports of the owner detectors (read each row's quantity and price key; never re-detect)
h '0 earlier reports with rows to price'; rg -l --pcre2 '\b(iac-cost-scan|k8s-availability-scan|metric-hygiene-scan|log-signal-scan|trace-propagation-scan|telemetry-config-scan|caching-scan|request-path-scan|retry-deadline-scan|llm-gateway-audit|connection-config-scan|warehouse-scan-audit|guardrail-scan|allocation-scan|spend-path-scan|storage-growth-scan|egress-trace)\b' -g '**/ai/audits/**/*.md' -g '**/ai/audits/*.md' "${ROOTS[@]}"; ck 0 $?
# 1 flat-rate shapes: fixed-size managed stores (size slugs, instance classes) and self-hosted backends with a disk cap
h '1 fixed-price shapes'; rg -n --pcre2 '\s--size\s+[a-z]{1,3}-[\w-]+|^\s*(size|instance_class|node_type|tier|sku_name|machine_type|node_size)\s*=\s*"[\w.-]+"|^\s*(retentionSize|retention_period|retention_deletes_enabled|block_retention|max_block_bytes)\s*[=:]|^\s*storage:\s*\d+[GT]i\b' -g '*.{tf,tofu,yaml,yml,md,sh}' "${X[@]}" "${ROOTS[@]}"; ck 1 $?
# 4 PX-1 money figures in Markdown (4a) → each judged against its own paragraph or table row for a date or a source (4b)
h '4 money figures in docs (count)'; rg -n --pcre2 '(?:US)?\$\s?\d[\d,.]*\s*(k|K|M)?\s*(/|per\s+|a\s+)(mo(nth)?|yr|year|hour|hr|h|day|GB|GiB|TB|TiB|1[kKM]|1,?000(,?000)?|M|million|request|req|node|seat|user|message|msg|SMS|segment|lookup|call|token|email)s?\b|\b\d[\d,.]*\s*(USD|EUR)\s*(/|per\s+)(mo(nth)?|yr|year|hour|GB)\b' -g '*.{md,mdx}' "${X[@]}" "${ROOTS[@]}" > "$OUT/px.txt"; ck 4a $?; wc -l < "$OUT/px.txt"
h '4 each figure: dated or UNDATED'; [ -s "$OUT/px.txt" ] && cut -d: -f1 "$OUT/px.txt" | sort -u | tr '\n' '\0' | xargs -0 awk -v HITS="$OUT/px.txt" '
  BEGIN { while ((getline l < HITS) > 0) { split(l, p, ":"); want[p[1] ":" p[2]] = 1 } }
  FNR == 1 { flush(); par = ""; n = 0 }
  function flush(   i, dated) { dated = (par ~ /(19|20)[0-9][0-9]-[01][0-9]|(as of|checked|verified|fetched|read|priced|quoted) [A-Za-z0-9]|https?:\/\/|\(source|bill(ed)? line|invoice/); for (i = 1; i <= n; i++) print hit[i] "\t" (dated ? "dated" : "UNDATED"); n = 0 }
  /^[ \t]*$/ || /^\|/ { if (/^\|/) { flush(); par = $0 } else { flush(); par = "" } }
  !/^[ \t]*$/ && !/^\|/ { par = par " " $0 }
  (FILENAME ":" FNR) in want { hit[++n] = FILENAME ":" FNR }
  /^\|/ { flush(); par = "" }
  END { flush() }' | sort | uniq
exit $RC
