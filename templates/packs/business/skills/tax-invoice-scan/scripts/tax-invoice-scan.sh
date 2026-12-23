#!/usr/bin/env bash
# tax-invoice-scan.sh: candidate lines for tax rates, bases, rounding, jurisdictions and for issued documents, credit notes, e-invoice builders and chains.
# Usage: OUT=<run folder outside the repo> bash tax-invoice-scan.sh [server-root ...]
#   Run from the repo root. Roots hold the server code (default: .), one argument each.
#   Manifests, migrations and CI files are always searched from the repo root.
# Output: "## <group>" then its hits, path:line:text. Group N feeds class N of SKILL.md. A hit is a candidate, not a finding.
# Exit: 0 every group ran; 2 a root is missing or a group is BLOCKED; 3 NOT-RUN (rg with PCRE2 is absent).
set -u
if [ $# -gt 0 ]; then ROOTS=("$@"); else ROOTS=(.); fi
for r in "${ROOTS[@]}"; do [ -e "$r" ] || { echo "BLOCKED: no such root: $r (nothing was searched)"; exit 2; }; done
rg --pcre2-version >/dev/null 2>&1 || { echo "NOT-RUN: rg with PCRE2 is absent. No class was searched: read the files by hand."; exit 3; }
OUT="${OUT:-$(mktemp -d "${TMPDIR:-/tmp}/tax-invoice.XXXXXX")}"; mkdir -p "$OUT/none"; BLOCKED=0; echo "run folder: $OUT"
h() { printf '## %s\n' "$1"; }
ck() { [ "$2" -lt 2 ] || { BLOCKED=$((BLOCKED + 1)); echo "$1 BLOCKED (rg exit $2): this group was not searched, never 0 hits"; }; }
CODE=(-g '*.{ts,mts,cts,js,mjs,cjs,py,rb,php,java,kt,go,cs}')
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/{dist,build,out,target,coverage,.next,.venv,generated,__generated__}/**'
   -g '!**/{test,tests,__tests__,spec,specs,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata,seeds,seeders}/**'
   -g '!**/*.{spec,test,e2e-spec,stories,d}.*' -g '!**/*.test-data.*' -g '!**/*.fixture*.*' -g '!**/test_*.py' -g '!**/*_test.go'
   -g '!**/{migrations,migration,db/migrate}/**' -g '!**/{locales,locale,i18n,translations}/**' -g '!**/{docs,ai,.claude}/**' -g '!**/*.min.*')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(?://|/\*|\*(?:\s|/|$)|#(?!\[))')
fl() { rg -l --pcre2 "$1" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" > "$OUT/$2.txt"; ck "$2" $?; F=(); while IFS= read -r f; do F+=("$f"); done < "$OUT/$2.txt"; [ ${#F[@]} -gt 0 ] || F=("$OUT/none"); }
TAXID='(?<![A-Za-z])(tax|vat|gst)(?=[A-Z_]|\b)|\b(tax|vat|gst)[A-Z_]\w*|(?<=[a-z])(Tax|Vat|VAT|Gst|GST)(?=[A-Z_]|\b)|\b(TAX|VAT|GST)(?=_|\b)'
NOW='(new Date\(|Date\.now\(|\bnow\b|timezone\.now|datetime\.(now|utcnow)|Time\.(now|current)|LocalDate\.now|Instant\.now|DateTime\.(Now|UtcNow|Today)|CURRENT_(DATE|TIMESTAMP))'
# F1 tax engines and e-invoice libraries — ranges from manifests (gate 2)
h F1; rg -n --no-heading --pcre2 '"(stripe|avatax|@avalara/[\w-]+|taxjar|@vertexinc/[\w-]+|xmlbuilder2|libxmljs2?|xml-crypto|node-forge|qrcode)"\s*:\s*"[^"]+"' -g '**/package.json' -g '!**/node_modules/**' .; ck F1a $?
rg -n --no-heading -i --pcre2 '^\s*["\x27]?(avalara|taxjar|stripe|lxml|signxml|drafthorse|factur-x)\b\s*[=<>~!^]|^\s*gem\s+["\x27](avatax|taxjar-ruby|stripe)["\x27]|"(avalara/avataxclient|horstoeko/zugferd|easybill/zugferd-php|josemmo/einvoicing)"\s*:|\b(mustangproject|ph-ubl)\b|<PackageReference Include="(Avalara\.AvaTax|s2industries\.ZUGFeRD)' -g '**/{pyproject.toml,requirements*.txt,poetry.lock,Gemfile,composer.json,pom.xml,build.gradle*,*.csproj}' -g '!**/node_modules/**' .; ck F1b $?
# 0 THE TAX SURFACE — files with tax-named identifiers and their line counts (0a: the set §1–§6 narrow); engine calls (0b)
h 0a; rg -c --pcre2 "$TAXID" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}"; ck 0a $?; fl "$TAXID" TAX
h 0b; rg -n -H --pcre2 '(?i)\b(automatic_tax|tax_behaviou?r|tax_code|taxCode|avatax|createTransaction|calculate_?tax\w*|tax\.calculations|tax_for_order|taxForOrder|tax_?rates?\.create)\b' "${F[@]}" | "${NC[@]}"; ck 0b ${PIPESTATUS[0]}
# 1 TX-1 a positive rate literal in a tax-named assignment (1a); effective-dating fields in tax files (1b: their absence is the candidate)
h 1a; rg -n -H --pcre2 '(?i)\b\w*(tax|vat|gst)_?\w*(rate|percent|pct|bps|basis_?points?)\w*\b\s*[!?]?\s*[:=]\s*(0?\.\d*[1-9]\d*|[1-9]\d{0,3}(\.\d+)?)\b' "${F[@]}" | "${NC[@]}"; ck 1a ${PIPESTATUS[0]}
h 1b; rg -n -H --pcre2 '(?i)\b(valid_?(from|to|until|since)|effective_?(from|to|at|date|on|since)|applies_?from|rate_?(start|end)s?_?(at|on)?)\b' "${F[@]}" | "${NC[@]}"; ck 1b ${PIPESTATUS[0]}
# 2 TX-2 the tax base — gross-up, back-out and tax-equals-price-times-rate shapes
h 2; rg -n -H --pcre2 '(?i)\b\w*(price|amount|total|sub_?total|net|base|gross)\w*\s*\*\s*\(\s*1\s*\+\s*\w*(tax|vat|gst|rate)\w*|/\s*\(\s*1\s*\+\s*\w*(tax|vat|gst|rate)\w*|\(\s*(100|10_?000)\s*\+\s*\w*(rate|bps?|percent|pct)\w*\s*\)|\b\w*(price|amount|total|gross|line)\w*\s*\*\s*\w*(tax|vat|gst)_?(rate|percent|pct)\w*' "${F[@]}" | "${NC[@]}"; ck 2 ${PIPESTATUS[0]}
# 3 TX-3 inclusive / exclusive carried on the price or the line
h 3; rg -n -H --pcre2 '(?i)\b(tax_?behaviou?r|(is_?)?tax_?inclusive|inclusive|prices?_?includes?_?tax|tax_?included|vat_?included|is_?gross|gross_?prices?)\b\s*[!?]?\s*(:|=(?!=)|\?\?)' "${F[@]}" | "${NC[@]}"; ck 3 ${PIPESTATUS[0]}
# 4 TX-4 every rounding call in a tax file (per line? per category? per document?) and line-tax sums
h 4; rg -n -H --pcre2 '(?i)(?<![.\w])(round\w*|quantize|setScale)\s*\(|\.(quantize|setScale|toFixed|round\w*)\s*\(|\bMath\.round\s*\(|\b(reduce|sum\w*)\s*\([^\n]*\b\w*(tax|vat|gst)' "${F[@]}" | "${NC[@]}"; ck 4 ${PIPESTATUS[0]}
# 5 TX-5 jurisdiction, reverse charge and exemption reasons
h 5; rg -n -H --pcre2 '(?i)\b(reverse_?charge\w*|tax_?exempt\w*|exempt(ion)?_?(reason|code|category)\w*|(vat|tax)_?category\w*|jurisdiction\w*|nexus|place_?of_?supply|tax_?(region|country|zone|state)\w*|ship_?(from|to)_?(country|state|address))\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 5 ${PIPESTATUS[0]}
# 6 TX-6 tax stated in the authority's currency
h 6; rg -n -H --pcre2 '(?i)\b(tax_?currency\w*|vat_?currency\w*|accounting_?currency\w*|functional_?currency\w*|TaxCurrencyCode|(tax|vat)_?amount_?(local|national|accounting|functional)\w*|BT-?111)\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 6 ${PIPESTATUS[0]}
# 7 IV-1 writes to issued documents: SQL (7a), ORM (7b), delete routes (7c); the status guard in those files (7d)
DOC='(invoice|receipt|credit_?note|debit_?note|bill)'
h 7a; rg -n -U --pcre2 "(?i)\\b(update|delete\\s+from)\\s+\"?\\w*$DOC\\w*\"?\\s+(set\\b|where\\b|as\\b)" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 7a ${PIPESTATUS[0]}
h 7b; rg -n --pcre2 '\b(nativeUpdate|nativeDelete|update|delete|remove|destroy|update_all|delete_all|updateMany|deleteMany|save|upsert)\s*\(\s*\w*(Invoice|Receipt|CreditNote|DebitNote)\w*\b|\.(invoice|receipt|creditNote)\w*\.(update|delete|updateMany|deleteMany|upsert)\(|\b(Invoice|Receipt|CreditNote)\w*(\.objects\.[^\n]*|::where\([^\n]*\)\s*->|\.where\([^\n]*\)\.)(update|delete|update_all|delete_all)\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 7b ${PIPESTATUS[0]}
h 7c; rg -n --pcre2 "(?i)@Delete\\([^)]*$DOC|\\b(router|app|r)\\.delete\\(\\s*[\"\\x27][^\"\\x27]*$DOC|Route::delete\\([^)]*$DOC|^\\s*delete\\s+[\"\\x27][^\"\\x27]*$DOC|@DeleteMapping\\([^)]*$DOC|\\bdef\\s+(destroy|delete)\\w*$DOC" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 7c ${PIPESTATUS[0]}
fl "(?i)\\b(class|interface|type|table|model)\\s+\\w*$DOC\\w*|\\b(create\\s+table|from|into|update)\\s+\"?\\w*$DOC\\w*\"?" IV
h 7d; rg -n -H --pcre2 '(?i)\b(status|state)\w*\s*(===?|!==?|==|\bin\b|\bnot\s+in\b|:)\s*[^\n]{0,60}\b(issued|finali[sz]ed|posted|submitted|cleared|transmitted|locked|draft)\b|\b(is_?(draft|issued|finali[sz]ed|locked))\b' "${F[@]}" | "${NC[@]}"; ck 7d ${PIPESTATUS[0]}
# 8 IV-2 credit notes (8a: the files) and the link to the original (8b)
h 8a; rg -l --pcre2 '(?i)\b(credit_?notes?|creditnote\w*|credit_?memos?|debit_?notes?|return_?receipts?)\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}"; ck 8a $?
h 8b; rg -n --pcre2 '(?i)\b(original_?(invoice|document|receipt)_?(id|uuid|number|ref)?\w*|billing_?reference|BillingReference|related_?invoice\w*|parent_?invoice\w*|corrects_?invoice\w*|reference_?(uuid|document|invoice)\w*|referenceUUID|returnOf)\b\s*[!?]?\s*[:=]' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 8b ${PIPESTATUS[0]}
# 9 IV-3 e-invoice builders in code (9a) vs the authority's validator in CI, scripts or tests (9b — tests are IN scope here)
h 9a; rg -l --pcre2 '(?i)\b(ubl|cii|xrechnung|zugferd|factur_?x|peppol|zatca|fatoora|e_?receipts?|e_?invoic\w*|einvoic\w*|ksef|eta_?(receipt|invoice|document)\w*)\b|\b(cbc|cac):\w+|urn:cen\.eu:en16931' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}"; ck 9a $?
V9='\b(kosit|validator-configuration|schematron|fatoora\s+-validate|en16931|xrechnung|peppol-bis|xmllint|preprod)\b'
h 9b; rg -n -i --pcre2 "$V9" -g '**/{Jenkinsfile,Makefile,azure-pipelines.yml,bitbucket-pipelines.yml}' -g '**/package.json' -g '**/{test,tests,spec,e2e,__tests__,scripts}/**' -g '**/*.{spec,test}.*' -g '!**/node_modules/**' .; ck 9b $?
# CI config lives in hidden paths: rg skips them unless --hidden, and an include glob does not override that (9b-ci)
rg -n -i --pcre2 --hidden "$V9" -g '**/.github/workflows/*.{yml,yaml}' -g '**/.gitlab-ci.yml' -g '!**/.git/**' -g '!**/node_modules/**' .; ck 9b-ci $?
# 10 IV-4 chain fields — previous hash / UUID, counters; a constant empty value is the first read
h 10; rg -n --pcre2 '(?i)\b(pih|previous_?(invoice_?|document_?|receipt_?)?(hash|uuid|id)|prev_?(hash|uuid)|previousUUID|icv|invoice_?counter\w*|(invoice|document|receipt)_?hash|chain_?hash)\b\s*[!?]?\s*[:=]' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 10 ${PIPESTATUS[0]}
# 11 IV-5 the issue date or tax point taken from the clock at render time (11a); party tax ids read from live settings (11b)
h 11a; rg -n --pcre2 "(?i)\\b(issue_?(date|d_?at)|issued_?(at|on)|date_?time_?issued|tax_?point|supply_?date|invoice_?date|document_?date)\\w*\\s*[!?]?\\s*[:=]\\s*[^;\\n]*$NOW" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 11a ${PIPESTATUS[0]}
h 11b; rg -n --pcre2 '(?i)\b(settings|config|tenant|company|merchant|org\w*|profile|seller)\w*\??\.(vat|tax)_?(id|number|no|registration\w*|rin)\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 11b ${PIPESTATUS[0]}
if [ "$BLOCKED" -gt 0 ]; then echo "done: $BLOCKED group(s) BLOCKED"; exit 2; fi
echo "done: every group ran"
