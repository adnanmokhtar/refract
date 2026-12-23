#!/usr/bin/env bash
# pricing-rule-scan.sh: candidate lines for money policy, units, exchange rates, discounts, snapshots, promotions, refunds and billing periods.
# Usage: OUT=<run folder outside the repo> bash pricing-rule-scan.sh [server-root ...]
#   Run from the repo root. Roots hold the server code (default: .), one argument each.
#   Manifests, migrations and CI files are always searched from the repo root.
# Output: "## <group>" then its hits, path:line:text. Group N feeds class N of SKILL.md. A hit is a candidate, not a finding.
# Exit: 0 every group ran; 2 a root is missing or a group is BLOCKED; 3 NOT-RUN (rg with PCRE2 is absent).
set -u
if [ $# -gt 0 ]; then ROOTS=("$@"); else ROOTS=(.); fi
for r in "${ROOTS[@]}"; do [ -e "$r" ] || { echo "BLOCKED: no such root: $r (nothing was searched)"; exit 2; }; done
rg --pcre2-version >/dev/null 2>&1 || { echo "NOT-RUN: rg with PCRE2 is absent. No class was searched: read the files by hand."; exit 3; }
OUT="${OUT:-$(mktemp -d "${TMPDIR:-/tmp}/pricing-rule.XXXXXX")}"; mkdir -p "$OUT/none"; BLOCKED=0; echo "run folder: $OUT"
h() { printf '## %s\n' "$1"; }
ck() { [ "$2" -lt 2 ] || { BLOCKED=$((BLOCKED + 1)); echo "$1 BLOCKED (rg exit $2): this group was not searched, never 0 hits"; }; }
CODE=(-g '*.{ts,mts,cts,js,mjs,cjs,py,rb,php,java,kt,go,cs}')
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/{dist,build,out,target,coverage,.next,.venv,generated,__generated__}/**'
   -g '!**/{test,tests,__tests__,spec,specs,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata,seeds,seeders}/**'
   -g '!**/*.{spec,test,e2e-spec,stories,d}.*' -g '!**/*.test-data.*' -g '!**/*.fixture*.*' -g '!**/test_*.py' -g '!**/*_test.go'
   -g '!**/{migrations,migration,db/migrate}/**' -g '!**/{locales,locale,i18n,translations}/**' -g '!**/{docs,ai,.claude}/**' -g '!**/*.min.*')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(?://|/\*|\*(?:\s|/|$)|#(?!\[))')   # drops comment-only lines
fl() { rg -l --pcre2 "$1" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" > "$OUT/$2.txt"; ck "$2" $?; F=(); while IFS= read -r f; do F+=("$f"); done < "$OUT/$2.txt"; [ ${#F[@]} -gt 0 ] || F=("$OUT/none"); }
# F1 money, billing and date libraries — ranges from manifests, exact versions from lockfiles (gate 2)
h F1; rg -n --no-heading --pcre2 '"(decimal\.js|big\.js|bignumber\.js|dinero\.js|@dinero\.js/core|currency\.js|stripe|chargebee|recurly|@paddle/paddle-node-sdk|date-fns|luxon|dayjs|moment)"\s*:\s*"[^"]+"' -g '**/package.json' -g '!**/node_modules/**' .; ck F1a $?
rg -n --no-heading --pcre2 '^\s*["\x27]?/?(decimal\.js|big\.js|bignumber\.js|dinero\.js|stripe)@\d[\w.-]*|"node_modules/(decimal\.js|big\.js|bignumber\.js|dinero\.js|stripe)":\s*\{' -g '**/{package-lock.json,pnpm-lock.yaml,yarn.lock}' -g '!**/node_modules/**' .; ck F1b $?
rg -n --no-heading -i --pcre2 '^\s*(money|money-rails|stripe|chargebee|recurly)\s+\(\d|^\s*gem\s+["\x27](money|money-rails|stripe)["\x27]|^\s*["\x27]?(py-moneyed|django-money|stripe|python-dateutil)\b\s*[=<>~!^]|\b(moneta|joda-money)\b|\b(shopspring|govalues)/decimal\b|"(brick/money|moneyphp/money|laravel/cashier[\w-]*|stripe/stripe-php)"\s*:|<PackageReference Include="(NodaMoney|Stripe\.net)"' -g '**/{Gemfile,Gemfile.lock,pyproject.toml,poetry.lock,uv.lock,requirements*.txt,pom.xml,build.gradle*,go.mod,composer.json,composer.lock,*.csproj}' -g '!**/node_modules/**' .; ck F1c $?
# 0 THE POLICY — money modules (0a, read each once: the register's source) and mode-less rounding calls or library globals (0b)
h 0a; rg -l --pcre2 '\b(function|const|let|def|fun|func|static|public|private)\s+(round\w*|\w*Round(ing)?\w*|to_?minor\w*|toMinor\w*|allocate\w*|split_?cents\w*|splitCents)\b|\b(class|struct|record)\s+(Money|Monetary|MoneyAmount)\b|\b(ROUND_HALF_\w+|RoundingMode\.\w+|MidpointRounding\.\w+)\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}"; ck 0a $?
h 0b; rg -n --pcre2 '\.quantize\(\s*[^,()]+(\([^()]*\))?\s*\)|\bMath\.Round\(\s*[^,()]+(\([^()]*\))?\s*\)|\.setScale\(\s*\d+\s*\)|\bDecimal\.set\(|\bBig\.(RM|DP)\s*=|\bBigNumber\.config\(|\bMoney\.(default_)?rounding_mode\s*=|\bgetcontext\(\)\.rounding\s*=|(?<![.\w])(?i:round)\(\s*[^,()]+(\([^()]*\))?\s*(,\s*\d\s*)?\)' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 0b ${PIPESTATUS[0]}
# 2 MP-2 unit drift — percent / bps / fraction scaled by hand (2a); an amount whose unit depends on a sibling type column (2b);
#   a hard-coded two-digit exponent in files that also carry a currency code (2c; KWD/BHD/OMR have 3, JPY/KRW 0)
h 2a; rg -n --pcre2 '(?i)\b\w*(percent|pct|bps|basis_?points?|rate)\b\s*[*/]\s*(100|10_?000)\b(?!\.\d)|\b(100|10_?000)\s*[*/]\s*\w*(percent|pct|bps|basis_?points?)\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 2a ${PIPESTATUS[0]}
h 2b; rg -n --pcre2 '(?i)\b\w*(discount|value|amount|fee|commission|reward|adjustment)_?(type|kind|unit|mode)\b\s*(===?|!==?|==|\bis\b|\bin\b)\s*\S|\bcase\s+["\x27]?(percent(age)?|fixed|flat|ratio)["\x27]?\s*[:=]' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 2b ${PIPESTATUS[0]}
fl '(?i)\bcurrency(_?code)?\b' CUR; h 2c; rg -n -H --pcre2 '(?i)\b\w*(cents|minor|amount|price|total|cost|fee|net|owed|balance|payout)\w*\)?\s*[*/]\s*100\b(?![.\d%])|\btoFixed\(\s*2\s*\)|\bdecimal_places\s*=\s*2\b|\*\s*0\.01\b' "${F[@]}" | "${NC[@]}"; ck 2c ${PIPESTATUS[0]}
# 3 MP-3 FX — conversion calls (3a); a rate stored beside a converted amount (3b: its absence is the candidate)
h 3a; rg -n --pcre2 '(?i)\b(convert\w*(currency|amount|money|price)\w*|\w*(currency|money|amount|price)_?convert\w*|exchange_?rates?|fx_?rates?|to_?currency|rate_?for|(resolve|fetch|lookup|get|load|current|latest)_?(fx_?|exchange_?)?rates?)\s*\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 3a ${PIPESTATUS[0]}
h 3b; rg -n --pcre2 '(?i)\b(fx|exchange|conversion)_?rate(_?(at|date|source|id|used))?\b\s*[!?]?\s*[:=]|\brate_?(at|date|source|snapshot)\b\s*[!?]?\s*:' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 3b ${PIPESTATUS[0]}
# 4 PR-1 composition — discount application sites (4a); in those files, the stacking flag and the floor at zero (4b)
fl '\b\w*[dD]iscount\w*\s*[*/](?!=)|\*\s*\(?\s*1\s*-\s*\w*([dD]iscount|[pP]ercent)|(?i)\b(total|sub_?total|price|amount)\w*\s*-=\s*\w*(discount|coupon|promo|voucher)' D4; h 4a; rg -n -H --pcre2 '\b\w*[dD]iscount\w*\s*[*/](?!=)|\*\s*\(?\s*1\s*-\s*\w*([dD]iscount|[pP]ercent)|(?i)\b(total|sub_?total|price|amount)\w*\s*-=\s*\w*(discount|coupon|promo|voucher)' "${F[@]}" | "${NC[@]}"; ck 4a ${PIPESTATUS[0]}
h 4b; rg -n -H --pcre2 '(?i)\b(stackable|combinable|can_?combine|exclusive|stacking_?(policy|rule|mode))\b|\bMath\.max\(\s*0\s*,|\bmax\(\s*0\s*,|\bGREATEST\(\s*0\s*,' "${F[@]}" | "${NC[@]}"; ck 4b ${PIPESTATUS[0]}
# 5 PR-2 snapshot — a catalog price read inside refund / invoice / credit / recalculation code
h 5; rg -n --pcre2 '(?i)\b(product|catalog|variant|sku|plan|offer|listing)s?\??\.(price|unit_?price|list_?price|base_?price|amount)\w*\b' -g '**/*{refund,invoice,credit,recalc,reprice,return,receipt,statement}*.{ts,js,py,rb,php,java,kt,go,cs}' -g '**/*{refund,invoice,credit,return}*/**/*.{ts,js,py,rb,php,java,kt,go,cs}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 5 ${PIPESTATUS[0]}
# 6 PR-3 eligibility base — a threshold compared with a subtotal (which subtotal: before or after the discount?)
h 6; rg -n --pcre2 '(?i)\b\w*(sub_?total|gross\w*|cart_?(total|value)|order_?(total|value)|basket_?total)\w*\s*(>=|>|<=|<)\s*\w*(free|threshold|min(imum)?_?(order|spend|amount|purchase)|tier)\w*|\b\w*(free_?ship\w*|threshold|min(imum)?_?(order|spend|amount|purchase))\w*\s*(<=|<|>=|>)\s*\w*(sub_?total|gross|cart_?total|order_?total)' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 6 ${PIPESTATUS[0]}
# 7 PR-4 promotion currency — fixed-amount promotions and stored credit (is a currency carried and compared?)
h 7; rg -n --pcre2 '(?i)\b(amount_?off|fixed_?(amount|discount|value)|value_?off|credit_?amount|store_?credit\w*|gift_?card_?(amount|balance|value))\b\s*[!?]?\s*[:=]' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 7 ${PIPESTATUS[0]}
# 8 PR-5 validity window — an expiry or window bound compared with the clock, in promotion code
NOW='(new Date\(|Date\.now\(|\bnow\b|timezone\.now|datetime\.(now|utcnow)|Time\.(now|current)|Date\.(today|current)|LocalDate\.now|Instant\.now|DateTime\.(Now|UtcNow|Today)|CURRENT_(DATE|TIMESTAMP))'
WIN='(expires?|expiry|expiration|valid_?(until|to|through|from)|ends?_?(at|on|date)|starts?_?(at|on|date))'
fl '(?i)\b(coupons?|promo(tion)?s?|vouchers?|gift_?cards?|referral_?codes?|campaigns?)\b' PRO
h 8; rg -n -H --pcre2 "(?i)\\b\\w*$WIN\\w*\\b[^;\\n]{0,40}(<=?|>=?)[^;\\n]{0,40}$NOW|$NOW[^;\\n]{0,40}(<=?|>=?)[^;\\n]{0,40}\\b\\w*$WIN|\\b\\w*$WIN\\w*(__(gt|gte|lt|lte)\\b|\\s*:\\s*\\{\\s*\\\$(gt|gte|lt|lte)\\b)" "${F[@]}" | "${NC[@]}"; ck 8 ${PIPESTATUS[0]}
# 9 PR-6 refund share — a refund priced from unit price × quantity (9a); refund-creating files (9b) minus files that read the prior refunds (9c)
h 9a; rg -n --pcre2 '(?i)\brefund\w*\s*[:+]?=\s*[^;\n]*\b(unit_?price|price|list_?price)\w*\b[^;\n]*\*\s*\w*(qty|quantity|count)\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 9a ${PIPESTATUS[0]}
h 9b; rg -l --pcre2 '(?i)\b\w*refund\w*\s*\((?!\s*\))' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}"; ck 9b $?
h 9c; rg -l --pcre2 '(?i)\b(already_?refunded|refunded_?(amount|total|cents|minor|sum)|total_?refunded|refundable\w*|remaining_?refund\w*|amount_?refunded)\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}"; ck 9c $?
# 10 BL-1 proration by hand, and provider settings that turn proration off or re-anchor without it
h 10; rg -n --pcre2 '(?i)\bprorat\w*|\bproration_behavior["\x27]?\s*[:=]\s*["\x27]none|\bbilling_cycle_anchor["\x27]?\s*[:=]\s*["\x27]now' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 10 ${PIPESTATUS[0]}
# 11 BL-2 month arithmetic in billing code — overflowing shapes and clamping libraries both listed (read which date it starts from)
fl '(?i)\b(billing|renew\w*|subscription|recurr\w*|installment|invoice_?run|next_?(charge|billing|payment)|period_?(start|end))\b' BIL
h 11; rg -n -H --pcre2 '\.set(UTC)?Month\(|\bget(UTC)?Month\(\)\s*\+\s*\w|\bAddDate\(\s*0\s*,\s*[1-9]|\.replace\(\s*month\s*=|\bmonth\s*[:=]\s*[\w.]*month\s*\+\s*1\b|\b(addMonths?|add_months|plusMonths|AddMonths|addMonthNoOverflow|addMonthsNoOverflow)\b|\brelativedelta\(\s*months|\.add\(\s*\d+\s*,\s*["\x27]months?["\x27]|\.plus\(\s*\{\s*months?\s*:|\+\s*\d+\.months?\b' "${F[@]}" | "${NC[@]}"; ck 11 ${PIPESTATUS[0]}
# 12 BL-3 period builders and inclusive month ends
h 12; rg -n -H --pcre2 '(?i)\b(current_?)?(period|cycle|billing_?period)_?(start|end)s?(_?(at|on|date))?\b\s*(=(?!=)|:\s*[\w.]*\()|\bendOf\(\s*["\x27]month|\bend_of_month\b|\blastDayOfMonth\b|23:59:59|\.999\b' "${F[@]}" | "${NC[@]}"; ck 12 ${PIPESTATUS[0]}
# 13 BL-4 metering files (the usage window is read in each)
h 13; rg -l --pcre2 '(?i)\b(usage_?(records?|events?)|meter(ed)?_?(events?|usage|readings?)|record_?usage|report_?usage|usage_?based)\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}"; ck 13 $?
if [ "$BLOCKED" -gt 0 ]; then echo "done: $BLOCKED group(s) BLOCKED"; exit 2; fi
echo "done: every group ran"
