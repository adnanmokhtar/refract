#!/usr/bin/env bash
# ledger-scan.sh: candidate lines for unbalanced, mutable or repeated postings, balance caches, reconciliation, erased or purged records, unguarded invariants.
# Usage: OUT=<run folder outside the repo> bash ledger-scan.sh [server-root ...]
#   Run from the repo root. Roots hold the server code (default: .), one argument each.
#   Manifests, migrations and CI files are always searched from the repo root.
# Output: "## <group>" then its hits, path:line:text. Group N feeds class N of SKILL.md. A hit is a candidate, not a finding.
# Exit: 0 every group ran; 2 a root is missing or a group is BLOCKED; 3 NOT-RUN (rg with PCRE2 is absent).
set -u
if [ $# -gt 0 ]; then ROOTS=("$@"); else ROOTS=(.); fi
for r in "${ROOTS[@]}"; do [ -e "$r" ] || { echo "BLOCKED: no such root: $r (nothing was searched)"; exit 2; }; done
rg --pcre2-version >/dev/null 2>&1 || { echo "NOT-RUN: rg with PCRE2 is absent. No class was searched: read the files by hand."; exit 3; }
OUT="${OUT:-$(mktemp -d "${TMPDIR:-/tmp}/ledger.XXXXXX")}"; mkdir -p "$OUT/none"; BLOCKED=0; echo "run folder: $OUT"
h() { printf '## %s\n' "$1"; }
ck() { [ "$2" -lt 2 ] || { BLOCKED=$((BLOCKED + 1)); echo "$1 BLOCKED (rg exit $2): this group was not searched, never 0 hits"; }; }
CODE=(-g '*.{ts,mts,cts,js,mjs,cjs,py,rb,php,java,kt,go,cs}')
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/{dist,build,out,target,coverage,.next,.venv,generated,__generated__}/**'
   -g '!**/{test,tests,__tests__,spec,specs,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata,seeds,seeders}/**'
   -g '!**/*.{spec,test,e2e-spec,stories,d}.*' -g '!**/*.test-data.*' -g '!**/*.fixture*.*' -g '!**/test_*.py' -g '!**/*_test.go'
   -g '!**/{migrations,migration,db/migrate}/**' -g '!**/{locales,locale,i18n,translations}/**' -g '!**/{docs,ai,.claude}/**' -g '!**/*.min.*')
M=(-g '**/{migrations,migration,db/migrate}/**' -g '**/*.sql' -g '**/schema.prisma' -g '**/db/schema.rb' -g '!**/node_modules/**' -g '!**/vendor/**')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(?://|/\*|\*(?:\s|/|$)|#(?!\[))')
fl() { rg -l --pcre2 "$1" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" > "$OUT/$2.txt"; ck "$2" $?; F=(); while IFS= read -r f; do F+=("$f"); done < "$OUT/$2.txt"; [ ${#F[@]} -gt 0 ] || F=("$OUT/none"); }
LT='(ledger|journal|posting|entries|entry_lines|wallet_?transactions?|balance_?transactions?|account_?entr(y|ies)|gl_\w+)'
# F1 ledger engines and payment providers (gate 2; §6 reads the providers)
h F1; rg -n --no-heading -i --pcre2 '"(tigerbeetle-node|@formance/[\w-]+|medici|stripe|@adyen/[\w-]+|@paypal/[\w-]+|braintree|@checkout\.com/[\w-]+|paymob\w*|moyasar\w*)"\s*:|^\s*["\x27]?(tigerbeetle|formance-sdk-python|stripe|adyen|paypalrestsdk|braintree)\b\s*[=<>~!^]|^\s*gem\s+["\x27](stripe|adyen-ruby-api-library|braintree)["\x27]|tigerbeetle-go|"stripe/stripe-php"|<PackageReference Include="(Stripe\.net|Adyen)' -g '**/{package.json,pyproject.toml,requirements*.txt,Gemfile,go.mod,composer.json,pom.xml,build.gradle*,*.csproj}' -g '!**/node_modules/**' .; ck F1 $?
# 0 THE INVENTORY — ledger tables in the schema (0a), ledger entities and table bindings in code (0b), triggers / CHECKs / grants on them (0c)
h 0a; rg -n -i --pcre2 "create\\s+table\\s+(if\\s+not\\s+exists\\s+)?[\"\\x60]?(\\w+[\"\\x60]?\\.)?[\"\\x60]?\\w*$LT\\w*|^\\s*model\\s+\\w*(ledger|journal|posting|entry|wallettransaction)\\w*\\s*\\{|create_table\\s+[:\"\\x27]\\w*$LT|Schema::create\\(\\s*[\"\\x27]\\w*$LT" "${M[@]}" .; ck 0a $?
# 0a Django lane: a table created by a migration, named by `options={"db_table": …}` or (no db_table) by the model name
rg -n -U -i --pcre2 "migrations\\.CreateModel\\(\\s*name\\s*=\\s*[\"\\x27]\\w*(ledger|journal|posting|entry|entries|wallettransaction|balancetransaction)\\w*[\"\\x27]|[\"\\x27]db_table[\"\\x27]\\s*:\\s*[\"\\x27]\\w*$LT" -g '**/migrations/*.py' -g '!**/node_modules/**' -g '!**/{.venv,venv,site-packages}/**' .; ck 0a-django $?
h 0b; rg -n --pcre2 "\\bclass\\s+\\w*(Ledger|Journal|Posting|WalletTransaction|BalanceTransaction)\\w*|(?i)\\b(table_?name|db_table|__tablename__|\\\$table|@Table\\(\\s*name)\\s*[:=(]?\\s*[\"\\x27]\\w*$LT" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 0b ${PIPESTATUS[0]}
h 0c; rg -n -i --pcre2 "create\\s+(constraint\\s+)?trigger\\s+\"?\\w+|deferrable(\\s+initially\\s+deferred)?|\\bcheck\\s*\\([^)\\n]*\\b(debit|credit|amount|balance)\\w*|\\b(revoke|grant)\\s+[\\w, ]*\\b(update|delete)\\b[^\\n]*\\bon\\b[^\\n]*$LT|before\\s+(update|delete)(\\s+or\\s+(update|delete))?\\s+on\\s+\"?\\w*$LT" "${M[@]}" .; ck 0c $?
fl "\\bclass\\s+\\w*(LedgerEntry|LedgerLine|JournalLine|JournalEntry|Posting|WalletTransaction|BalanceTransaction|Ledger)\\w*(Entity|Model|Record)?\\b|(?i)\\b(table_?name|db_table|__tablename__|\\\$table|@Table\\(\\s*name)\\s*[:=(]?\\s*[\"\\x27]\\w*$LT|\\b(insert\\s+into|update|delete\\s+from)\\s+\"?\\w*$LT\\w*\"?\\s" LED; L=("${F[@]}")   # the files that bind or write a ledger table; 1b, 2c, 3b, 5b, 7a and 10a read them
# 1 LG-1 balance asserted in code (1a); entry rows written by a single insert (1b: read whether the writer writes ≥ 2 legs and checks the sum)
h 1a; rg -n --pcre2 '(?i)\bassert\w*balanc\w*|\b\w*debits?\w*\s*(===?|!==?|==|!=)\s*\w*credits?\b|\bsum\w*debit\w*\s*(===?|!==?)|\b(unbalanced|not_?balanced|must_?balance|imbalance)\w*' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 1a ${PIPESTATUS[0]}
h 1b; rg -n -U --pcre2 "(?i)\\binsert\\s+into\\s+\"?\\w*$LT\\w*\"?|\\b(create|insert|persist|save|bulk_?create|insert_?all|createMany|insertMany|add)\\s*\\(\\s*(new\\s+)?\\w*(Ledger|Journal|Posting|Entry|WalletTransaction)\\w*\\b" "${L[@]}" | "${NC[@]}"; ck 1b ${PIPESTATUS[0]}
# 2 LG-2 UPDATE / DELETE on ledger tables: SQL (2a), ORM (2b); mutable markers on ledger entities (2c)
h 2a; rg -n -U --pcre2 "(?i)\\b(update|delete\\s+from)\\s+\"?(\\w+\"?\\.\"?)?\\w*$LT\\w*\"?\\s+(set\\b|where\\b|as\\b|using\\b)" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 2a ${PIPESTATUS[0]}
h 2b; rg -n -U --pcre2 '\b(nativeUpdate|nativeDelete|update|delete|remove|destroy|update_all|delete_all|updateMany|deleteMany|update_column|update_columns)\s*\(\s*\w*(Ledger|Journal|Posting|Entry|WalletTransaction|BalanceTransaction)\w*\b|\.(ledger\w*|journal\w*|posting\w*|walletTransaction\w*)\.(update|delete|updateMany|deleteMany|upsert)\(|\b(Ledger|Journal|Posting|WalletTransaction)\w*(\.objects\.[^\n]*|::where\([^\n]*\)\s*->|\.where\([^\n]*\)\.)(update|delete|update_all|delete_all)\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 2b ${PIPESTATUS[0]}
h 2c; rg -n -H --pcre2 '(?i)@UpdateDateColumn|\bonUpdate\s*:|\bparanoid\s*:\s*true|\bSoftDeletes?\b|acts_as_paranoid|\bdeleted_?at\b\s*[!?]?\s*[:=]|\bupdated_?at\b\s*[!?]?\s*[:=]' "${L[@]}" | "${NC[@]}"; ck 2c ${PIPESTATUS[0]}
# 3 LG-3 unique keys on ledger tables (3a, schema); idempotency / source keys and conflict handling in ledger code (3b)
h 3a; rg -n -i --pcre2 "\\bunique\\b[^\\n]{0,160}$LT|$LT\\w*[^\\n]{0,160}\\bunique\\b|@@unique\\(|add_index\\s+[:\"\\x27]\\w*$LT[^\\n]*unique" "${M[@]}" .; ck 3a $?
h 3b; rg -n -H --pcre2 '(?i)\b(idempotency_?key|source_?(type|id|ref)|external_?(id|ref)|event_?id|dedupe_?key|reference_?(id|key))\b|\bon\s+conflict\b|\bupsert\b|get_or_create|firstOrCreate|find_or_create' "${L[@]}" | "${NC[@]}"; ck 3b ${PIPESTATUS[0]}
# 4 LG-4 balance-cache writes (4a); a drift sweep that compares the cache with the entries (4b)
h 4a; rg -n --pcre2 '(?i)\b\w*(wallet|account|acct|ledger|holder|customer|merchant|courier)\w*\.\w*(balance|available)\w*\s*(\+|-)?=(?!=)|\bset\s+"?\w*balance\w*"?\s*=\s*"?\w*balance|\w*balance\w*["\x27]?\s*:\s*\{\s*(increment|decrement)\b|\bF\(\s*["\x27]\w*balance|->(increment|decrement)\(\s*["\x27]\w*balance' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 4a ${PIPESTATUS[0]}
h 4b; rg -n --pcre2 '(?i)\b\w*(balance_?drift|recompute_?balance|rebuild_?balance|verify_?balance|balance_?(check|audit|sweep|recon\w*)|reconcile_?balance)\w*\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 4b ${PIPESTATUS[0]}
# 5 LG-5 one transfer across two currencies (5a); currency fields in ledger code (5b)
h 5a; rg -n --pcre2 '(?i)\b(from|source|src|debit)_?currency\b|\b(to|target|dest|destination|credit)_?currency\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 5a ${PIPESTATUS[0]}
h 5b; rg -n -H --pcre2 '(?i)\bcurrency\w*\b\s*[!?]?\s*[:=](?!=)' "${L[@]}" | "${NC[@]}"; ck 5b ${PIPESTATUS[0]}
# 6 LG-6 reconciliation code that names a money movement (6a, files) and ingestion of the provider's balance transactions, payouts or statements (6b)
fl '(?i)\breconcil\w*' REC; h 6a; rg -l --pcre2 '(?i)\b(payouts?|settlements?|payments?|psp|provider|bank|cod|collections?|clearing|balance_?transactions?)\b' "${F[@]}"; ck 6a $?
h 6b; rg -n --pcre2 '(?i)\b(balance_?transactions?|balanceTransactions|payouts\.(list|retrieve)|settlement_?(report|file|batch)\w*|bank_?statement\w*|remittance\w*)\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 6b ${PIPESTATUS[0]}
# 7 LG-7 reversal postings in ledger code (7a); capture posted as authorised vs received (7b)
h 7a; rg -n -H --pcre2 '(?i)\b\w*(revers|void|refund|chargeback|dispute|correction)\w*\s*\(' "${L[@]}" | "${NC[@]}"; ck 7a ${PIPESTATUS[0]}
h 7b; rg -n --pcre2 '(?i)\bamount_?(received|captured|to_?capture|capturable|authori[sz]ed)\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 7b ${PIPESTATUS[0]}
# 8 FR-1 deletion and offboarding flows (8a, files); in them, writes that reach records of fact (8b)
fl '(?i)\b(delete_?account|delete_?user|delete_?customer|delete_?tenant|destroy_?tenant|close_?account|erase\w*|anonymi[sz]\w*|pseudonymi[sz]\w*|offboard\w*|forget_?me|right_?to_?(be_?forgotten|erasure)|gdpr\w*)\b' DEL
h 8a; cat "$OUT/DEL.txt"
h 8b; rg -n -H --pcre2 '(?i)\b(delete\s+from|truncate)\s+"?\w*(invoice|order|payment|ledger|journal|transaction|receipt|payout|refund)\w*|\bdrop\s+schema\b|\b\w*(invoice|order|payment|ledger|journal|transaction|receipt|payout|refund)\w*(repository|repo|Entity|Model)?\w*\s*[.,]\s*\w*(delete|destroy|remove|nativeDelete|deleteMany|delete_all)\w*\s*\(|\b(nativeDelete|deleteMany|remove|destroy)\s*\(\s*\w*(Invoice|Order|Payment|Ledger|Journal|Transaction|Receipt|Payout|Refund)\w*' "${F[@]}" | "${NC[@]}"; ck 8b ${PIPESTATUS[0]}
# 9 FR-2 purge / retention jobs that name a record of fact (9a, files) and the periods they use (9b)
fl '(?i)\b(retention\w*|purge\w*|prune\w*|older_?than|expire_?after)\b' RET; h 9a; rg -l --pcre2 '(?i)\b(invoices?|orders?|payments?|ledger|journal|transactions?|receipts?|payouts?|refunds?)\b' "${F[@]}" > "$OUT/RETF.txt"; ck 9a $?; cat "$OUT/RETF.txt"; F=(); while IFS= read -r f; do F+=("$f"); done < "$OUT/RETF.txt"; [ ${#F[@]} -gt 0 ] || F=("$OUT/none")
h 9b; rg -n -H --pcre2 '(?i)interval\s*["\x27]?\s*\d+\s*(year|month|day)s?|\b\d+\s*\*\s*365\b|\b(years?|months?|days?)\s*:\s*\d+|\bsub(Years|Months|Days)\(|\brelativedelta\(\s*(years|months|days)|\.years?\.ago\b|\btimedelta\(\s*days\s*=\s*\d{3,}|\b\w*retention\w*\s*[!?]?\s*[:=]\s*\d' "${F[@]}" | "${NC[@]}"; ck 9b ${PIPESTATUS[0]}
# 10 FR-3 personal data copied into ledger rows (10a); anonymisers that touch issued documents (10b — read in the 8a files)
h 10a; rg -n -H --pcre2 '(?i)\b\w*(email|phone|first_?name|last_?name|full_?name|customer_?name|buyer_?name|address|national_?id)\w*\b\s*[!?]?\s*[:=](?!=)' "${L[@]}" | "${NC[@]}"; ck 10a ${PIPESTATUS[0]}
fl '(?i)\b(anonymi[sz]\w*|pseudonymi[sz]\w*|erase\w*|redact\w*)\b' ANO; h 10b; rg -n -H --pcre2 '(?i)\b(invoice|receipt|credit_?note|buyer|billing_?address)\w*' "${F[@]}" | "${NC[@]}"; ck 10b ${PIPESTATUS[0]}
# 11 DM-1 invariants enforced in the schema (11a: CHECKs on guarded columns) and guards in code (11b)
h 11a; rg -n -i --pcre2 '\bcheck\s*\([^)\n]*\b\w*(balance|quantity|qty|stock|on_?hand|available|reserved|amount|total|debit|credit|limit|quota)\w*"?\s*(>=|>|<=|<|between|<>)' "${M[@]}" .; ck 11a $?
h 11b; rg -n --pcre2 '(?i)\bif\s*\(?[^\n]{0,80}\b\w*(balance|stock|on_?hand|available|reserved|quota|remaining)\w*\s*(<|<=)\s*[\w.(]' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 11b ${PIPESTATUS[0]}
# 12 DM-2 bulk or raw writes to guarded columns — the paths that skip the guard
h 12; rg -n -U --pcre2 '(?i)\bupdate\s+"?\w+"?\s+set\b[^;`]{0,200}?\b\w*(balance|stock|quantity|on_?hand|available|reserved)\w*"?\s*=|\b(update_all|updateMany|nativeUpdate|bulk_update|update_columns?)\s*\([^\n]*\b\w*(balance|stock|quantity|on_?hand|available|reserved)\w*|\.objects\.[^\n]*\.update\([^\n]*\b\w*(balance|stock|quantity|on_?hand|available|reserved)' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 12 ${PIPESTATUS[0]}
if [ "$BLOCKED" -gt 0 ]; then echo "done: $BLOCKED group(s) BLOCKED"; exit 2; fi
echo "done: every group ran"
