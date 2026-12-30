#!/usr/bin/env bash
# transaction-scan.sh: the candidate lists behind this skill's page. Every line printed is a candidate, not a finding.
# Usage: transaction-scan.sh [root]      root defaults to the current folder; paths print relative to it
#   MAX=60   lines shown per group (0 = all); the full list of a longer group stays in the file it names
# Output: one "== <group>: <count>" line per group, its hits under it, "note:" for what a lane could not read.
# Exit: 0 every lane ran, 3 a lane printed NOT-RUN, 2 bad root.
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
HERE="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "${1:-.}" 2>/dev/null || { echo "NOT-RUN: no such folder: ${1:-.}"; exit 2; }
command -v rg >/dev/null 2>&1 || { echo 'NOT-RUN (rg not installed): search by hand with the words on the page'; exit 3; }
rg --pcre2-version >/dev/null 2>&1 || { echo 'NOT-RUN (this rg has no PCRE2): search by hand with the words on the page'; exit 3; }
MAX="${MAX:-60}"; RC=0; G=""; GN=0
RUN="$(mktemp -d "${TMPDIR:-/tmp}/transaction-scan.XXXXXX")" || { echo 'NOT-RUN (no writable temp folder)'; exit 3; }
exec 3>&1 4>&2
g() {   # close the open group (count, hits, notes), then open the one named
  exec 1>&3 2>&4
  if [ -n "$G" ]; then
    n=$(grep -c '' "$RUN/g$GN"); echo "== $G: $n"
    if [ "$MAX" -gt 0 ] && [ "$n" -gt "$MAX" ]; then head -n "$MAX" "$RUN/g$GN" | cut -c1-300; echo "   ... $((n - MAX)) more in $RUN/g$GN"
    elif [ "$MAX" -gt 0 ]; then cut -c1-300 "$RUN/g$GN"; else cat "$RUN/g$GN"; fi
    if grep -q '^NOT-RUN' "$RUN/g$GN"; then RC=3; fi
    if grep -v 'No files were searched' "$RUN/e" | grep -qiE '^(rg|xargs|fatal|python3?|Traceback|.*(command not found|Error)):?'; then echo "   NOT-RUN in part: $(grep -v 'No files were searched' "$RUN/e" | head -n 3 | tr '\n' ' ' | cut -c1-300)"; RC=3
    elif grep -q 'No files were searched' "$RUN/e"; then echo '   note: no file of this lane in the tree'
    elif [ -s "$RUN/e" ]; then sed 's/^ */   note: /' "$RUN/e" | head -n 5; fi
  fi
  G="$1"; GN=$((GN + 1)); if [ -n "$G" ]; then exec 1>"$RUN/g$GN" 2>"$RUN/e"; fi
}

X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/dist/**' -g '!**/build/**' -g '!**/target/**' -g '!**/.venv/**' -g '!**/.next/**'
   -g '!**/generated/**' -g '!**/temp/**' -g '!*.{md,mdx,json,lock,snap,map,svg,txt,csv}' -g '!**/*.min.*' -g '!**/docs/**' -g '!/ai/**'
   -g '!**/{test,tests,spec,e2e,__tests__,__mocks__,mocks,__snapshots__,fixtures,__fixtures__,testdata,seeds,seeders,factories}/**'
   -g '!**/*{.,_,-}{test,spec,e2e-spec,mock,stories,test-data}.*' -g '!**/test_*.py' -g '!**/conftest.py'
   -g '!**/migrations/**' -g '!**/db/migrate/**' -g '!**/{locales,locale,i18n,translations}/**')
NC=(rg -v --pcre2 '^[^:]+[:-]\d+[:-]\s*(//|/\*|\*(\s|/|$)|#(?!\{)|<!--|--\s)')   # drops comment-only hit and context lines
TXO='\$transaction\(|\.transactional\(|@Transactional\b|\b(dataSource|manager|entityManager|em|orm|sequelize|knex|db|database|conn|connection|client|prisma|tx|trx)\.transaction\(|\b(start|begin)Transaction\(|\bwithTransaction\(|\.query\(\s*["\x27\x60]BEGIN\b|\btransaction\.atomic\b|\bATOMIC_REQUESTS\b|\bbegin_nested\(|\bsession\.begin\(|\btransaction(\(\s*\w+:[^)]*\))?\s+do\b|DB::(transaction|beginTransaction)\(|\.Transaction\(\s*func\b|\.BeginTx?\(|\bBeginTransaction(Async)?\(|\bTransactionTemplate\b|\bRepo\.transact(ion)?\('
TXW='\b(this\.)?(tx|txn|trx|uow|unitOfWork|transaction(Port|Service|Manager|Runner)?)\.(run|execute|transaction|transactional|wrap|perform|inTransaction|withTransaction)\('   # extend with 0b
IO='\bfetch\(|\baxios(\.\w+)?\(|\bgot(\.\w+)?\(|\bky\.\w+\(|\bhttpService\.\w+\(|\bthis\.http\.\w+\(|\bHttp::\w+|\bGuzzle|\b(requests|httpx|aiohttp)\.\w+\(|\burlopen\(|Net::HTTP|HTTParty|Faraday|RestClient|\b(restTemplate|webClient|restClient|httpClient)\.\w+\(|\bhttp\.(Get|Post|Do)\(|\bclient\.Do\(|\b(Get|Post|Put|Send)Async\(|\b\w*[qQ]ueue\.add(Bulk)?\(|\.(publish|sendMessage|produce|enqueue|perform_later|perform_async|delay|apply_async)\(|\b(producer|kafkaTemplate|rabbitTemplate|jmsTemplate|sqs|sns|pubsub)\.\w+\(|Mail::\w+|\b(mailer|mailService|transporter|mailSender)\.\w+\(|\bsend_?[mM]ail\(|\.deliver_now\b|\bstripe\.\w+\.|Stripe::|\b(openai|anthropic)\.\w+|\.(messages|completions)\.create\(|\bs3\.\w+\(|\bPutObjectCommand\b|\bsetTimeout\(|\btime\.sleep\(|\bThread\.sleep\('
OUT='\b(this\.|self\.|@)?\w*(client|Client|gateway|Gateway|provider|Provider|Api|psp|Psp|mailer|Mailer|sms|Sms|notifier|Notifier|webhook|Webhook|publisher|Publisher|producer|Producer|storage|Storage|bucket|Bucket|llm|Llm|sender|Sender|dispatcher|Dispatcher)s?\.(?!(query|release|connect|end|execute|transaction|begin|commit|rollback)\b)\w+\(|\b(this\.|self\.|@)?\w*(carrier|Carrier|courier|Courier|payment|Payment|notification|Notification)\.(?!(query|release|connect|end|execute|transaction|begin|commit|rollback|find\w*|get\w*By\w*|count\w*|exists\w*|save\w*|persist\w*|insert\w*|upsert\w*|delete\w*|remove\w*|load\w*|lock\w*)\b)\w+\('   # domain nouns name repositories too: singular receivers only, repository verbs dropped
LOOP='\bfor\s*\(|\bfor\s+await\b|\.forEach\(|\bwhile\s*\(|\.map\(\s*async\b|^\s*for\s+\w+(\s*,\s*\w+)*\s+in\s|\.(each|find_each|find_in_batches)\s+do\b|\bforeach\s*\(|\bfor\s+[\w, _]+:=\s*range\b|\bEnum\.(map|each)\('
C='balance|credits?|stock|quantity|qty|points|uses|use_?count|used_?count|usage_?count|redemptions?|remaining|seats|quota|inventory|available|votes?|price|amount|total|wallet|refund|payout|fee|cents'   # value fields → logic-race-scan
T="$RUN"   # per-run files: two runs never share one
WIN=(python3 -I -B "$HERE/tx-window.py")
g '0 files per language'
for t in js ts py go java kotlin ruby php cs elixir; do printf '%s=%s ' "$t" "$(rg --files -t "$t" "${X[@]}" . | wc -l | tr -d ' ')"; done; echo   # 0 = lane absent

# 0. Context. 0a every opener (the population §1, §2, §4, §6 and §10 read); 0b the project's wrappers around them.
g '0a transaction openers'
rg -n --pcre2 "${TXO}|${TXW}" "${X[@]}" . | "${NC[@]}"
g '0b wrappers around them'
rg -l0 --pcre2 "${TXO}" "${X[@]}" . | xargs -0 -r rg -n --pcre2 '\(\s*\w+\s*:\s*\(\s*\w+\s*:\s*(EntityManager|SqlEntityManager|QueryRunner|PrismaClient|Prisma\.TransactionClient|Knex\.Transaction|Transaction|\w*Tx\w*)\b[^)]*\)\s*=>|^\s*(export\s+)?(async\s+)?function\s+\w*([Tt]ransaction|[Aa]tomic|[Uu]nitOfWork|Tx)\w*\s*[<(]|^\s*(public\s+|private\s+|protected\s+)?(async\s+)?(run|execute|perform|inTransaction|withTransaction)\s*(<[^>]*>)?\s*\((?:[^()]|\([^()]*\))*\)\s*(:\s*[^{]+)?\{|^\s*def\s+\w*(transaction|atomic|unit_of_work)\w*\s*\(|^\s*func\s+(\([^)]*\)\s*)?\w*(Tx|Transaction)\w*\s*\('
# 1. Inside an opener's block (40 lines at most, cut at its closing brace; each line names the opener): 1a direct I/O;
#    1b a call on an outbound-named dependency (follow it one hop).
g '1a network or file I/O inside a transaction'
rg -n -A40 --null --pcre2 "${TXO}|${TXW}" "${X[@]}" . | "${WIN[@]}" | rg --pcre2 "^[^:]+[-:]\d+[-:].*(${IO})" | "${NC[@]}"
g '1b call on an outbound client inside a transaction'
rg -n -A40 --null --pcre2 "${TXO}|${TXW}" "${X[@]}" . | "${WIN[@]}" | rg --pcre2 "^[^:]+[-:]\d+[-:].*(${OUT})" | "${NC[@]}"
# 2. Writes outside the transaction they sit in: 2a the outer client inside a handle-passing callback; 2b MikroORM raw execute
#    inside one (is the transaction context passed?); 2c a callback taking no handle from a helper that passes one; 2d Sequelize
#    calls without { transaction }; 2e Django catching a database error inside atomic().
g '2a outer client used inside a transaction'
rg -n -A30 --pcre2 '\$transaction\(\s*async\s*\(\s*\w+|\.transaction\(\s*(["\x27]\w[\w ]*["\x27]\s*,\s*)?(async\s*)?\(?\s*\w+\s*\)?\s*=>|\.Transaction\(func\(\w+ \*gorm\.DB\)' "${X[@]}" . | rg --pcre2 '^[^:]+-\d+-.*(\b(this\.)?prisma\.\w+\.\w+\(|\bthis\.\w+(Repository|Repo)\.\w+\(|\b(dataSource|AppDataSource)\.(manager|getRepository)\b|\bgetRepository\(|\b(knex|db)(\(\s*["\x27]|\.(select|insert|update|delete|query|execute)\()|\bdb\.(Create|Save|Updates?|Delete|First|Find|Exec|Raw|Model|Where)\()' | "${NC[@]}"
g '2b raw execute inside a transaction: is its context passed?'
rg -n -A30 --pcre2 "\.transactional\(|${TXW}" "${X[@]}" . | rg --pcre2 '^[^:]+-\d+-.*getConnection\([^)]*\)\s*\.execute\b' | "${NC[@]}"
g '2c callback that takes no handle'
rg -n --pcre2 '\b(withTransaction|transaction)\(\s*async\s*\(\s*\)\s*=>' "${X[@]}" . | "${NC[@]}"
g '2d Sequelize call without the transaction'
rg -n -A30 --pcre2 'sequelize\.transaction\(\s*async' "${X[@]}" . | rg --pcre2 '^[^:]+-\d+-.*\.(create|update|destroy|findOne|findAll|save|increment|bulkCreate|upsert)\((?![^)\n]*\btransaction\b)'
g '2e database error caught inside atomic()'
rg -n -U --pcre2 'with\s+transaction\.atomic\(\)[^\n]*:\n(?:[ \t]+[^\n]*\n){0,25}?[ \t]+except\s+(IntegrityError|DatabaseError)\b' -t py "${X[@]}" .
# 3. Lock acquisitions (3a) and the files taking two or more (3b): the input to the lock-order table.
LOCK='\bfor\s+(no\s+key\s+)?update\b|\bfor\s+share\b|forUpdate\(|lockForUpdate|select_for_update|with_for_update|\bwith_lock\b|\.lock!|LockMode\.PESSIMISTIC\w*|setLock\(|\block:\s*(\w+\.)?LOCK\.|clause\.Locking|@Lock\(|LockModeType\.PESSIMISTIC|pg_advisory_(xact_)?lock\(|\bGET_LOCK\(|\bLOCK\s+TABLE'
g '3a lock acquisitions'
rg -n -i --pcre2 "${LOCK}" "${X[@]}" . | "${NC[@]}"
g '3b files taking two or more'
rg -n -i --pcre2 "${LOCK}" "${X[@]}" . | "${NC[@]}" | cut -d: -f1 | uniq -c | awk '$1 > 1'
# 4. Isolation levels and optimistic versions (4a); files setting an isolation level with no retry vocabulary (4b).
ISO='\bisolation_?[lL]evel\b|ISOLATION\s+LEVEL|\bisolation:\s*:\w+|IsolationLevel\.\w+|Isolation\.(SERIALIZABLE|REPEATABLE_READ)|\bLevel(Serializable|RepeatableRead|Snapshot)\b|["\x27](Serializable|SERIALIZABLE|RepeatableRead|REPEATABLE[ _]READ)["\x27]'
VER='\bversion\s*:\s*true\b|@Version(Column)?\b|\block_version\b|\bversion_id_col\b|\boptimisticLock\b'
RETRY='\b40001\b|\b40P01\b|\b1213\b|serialization_failure|SerializationFailure|could not serialize|deadlock_detected|DeadlockDetected|P2034|OptimisticLock(Error|Exception)|StaleObjectError|StaleDataError|ObjectOptimisticLockingFailure|CannotAcquireLock|PessimisticLockingFailure|DeadlockLoser|TransientTransactionError|ConcurrencyConflict\w*|@Retryable|\bretr(y|ies)\w*\b|\battempts\b'
g '4a isolation levels and version columns'
rg -n --pcre2 "${ISO}|${VER}" "${X[@]}" . | "${NC[@]}"
g '4b isolation level with no retry'
rg -l0 --pcre2 "${ISO}" "${X[@]}" . | xargs -0 -r rg --files-without-match --pcre2 "${RETRY}"   # not -L: in rg that is --follow
# 5. Status-filtered reads in worker, relay, poller and scheduler files (5a), against the skip-locked evidence (5b).
g '5a status reads in workers'
rg --files "${X[@]}" . | rg -i '(worker|processor|consumer|relay|poller|cron|schedul|dispatch|outbox|queue|jobs?)[^/]*$' | tr '\n' '\0' | xargs -0 -r rg -n -i --pcre2 '\b(status|state)\b["\x27]?\s*(:|=|==|===|=>|\bin\b)\s*[\[(]?\s*["\x27:]?(pending|queued|ready|new|scheduled|waiting|retry|unprocessed|unsent)\b|\b(processed_?at|sent_?at|published_?at|claimed_?at|locked_?at|dispatched_?at)\b\s*(:\s*null|IS\s+NULL|__isnull|=\s*None|\.is_\(None\))' | "${NC[@]}"
g '5b SKIP LOCKED evidence'
rg -n -i --pcre2 'skip\s+locked|skipLocked|skip_locked|PESSIMISTIC_PARTIAL_WRITE|setOnLocked\(|SKIP_LOCKED' "${X[@]}" . | "${NC[@]}"
# 6. Loops within 40 lines of an opener (6a; also feeds §3 and §10); request-wide transactions (6b); unmanaged begins (6c).
g '6a loop inside a transaction'
rg -n -A40 --null --pcre2 "${TXO}|${TXW}" "${X[@]}" . | "${WIN[@]}" | rg --pcre2 "^[^:]+-\d+-.*(${LOOP})" | "${NC[@]}"
g '6b request-wide transaction'
rg -n --pcre2 'ATOMIC_REQUESTS\s*[:=]\s*True|around_action\s+:\w*transaction|useGlobalInterceptors\([^)]*Transaction|APP_INTERCEPTOR[^\n]*Transaction|\bTransactionInterceptor\b' -t py -t ruby -t ts -t js -t java -t kotlin "${X[@]}" . | "${NC[@]}"
g '6b2 request-wide transaction, config'
rg -n --pcre2 'open-in-view|open_in_view|ATOMIC_REQUESTS' -g '*.{yml,yaml,properties,env,toml}' "${X[@]}" .   # 6b config half
g '6c begin with no managed end'
rg -n --pcre2 '=\s*await\s+[\w.]+\.transaction\(\s*\)|\b(start|begin)Transaction\(\s*\)|DB::beginTransaction\(|\.Begin(Tx)?\(|BeginTransaction(Async)?\(|query\(\s*["\x27\x60]BEGIN\b' "${X[@]}" . | "${NC[@]}"
# 7. Write-skew shapes: a range-overlap predicate, a single "default"/"primary" flag, an at-least-one count on roles or members.
g '7 check over several rows, then write'
rg -n --pcre2 '\b(start|from|begin|starts|valid_from|check_in)\w*\s*(<=?|>=?|\$lte?|\$gte?|__lte?|__gte?|lte?:|gte?:)[^\n]{0,80}\b(end|to|until|ends|valid_to|check_out)\w*\b|\bis_?(default|primary|main|current)\b\s*(:|=|==)\s*(true|True|1)\b|\bisDefault\b\s*:\s*true|\bisPrimary\b\s*:\s*true|\b(count|countBy|exists|existsBy)\w*\([^)]*\b(admin|owner|role|on_?call|member)s?\b' "${X[@]}" . | "${NC[@]}"
# 8. A read-modify-write within 6 lines of a persist, on either side. 8a non-value fields (this skill); 8b value fields (→ logic-race-scan).
RMW='(?:(\.|->)\s*\w+\s*([-+]=|\+\+|--)|\b(?<f>\w+)["\x27]?\s*(:|=>|=)\s*\$?\w+(\.|->)\k<f>\s*[-+]\s*[\w.(]|\bset(?<s>[A-Z]\w*)\s*\([^)]*get\k<s>\(\)\s*[-+]|\.\.\.\s*\w+(\.\w+)?\.(settings|preferences|prefs|metadata|meta|config|options|attributes|extra|flags)\b)'
g '8a read, change, write back'
rg -n -U --pcre2 "(?J)${RMW}[^\n]*\n(?:[^\n]*\n){0,6}?[^\n]*\b(save|flush|persist\w*|update|upsert|commit|Save|Updates?|save!)\s*\(|\b(update\w*|upsert|save|persist\w*|Updates?|Save)\s*\([^\n]*\n(?:[^\n]*\n){0,4}?[^\n]*${RMW}" "${X[@]}" . | rg --pcre2 "^[^:]+:\d+:.*${RMW}" | "${NC[@]}" > "$T/rmw.txt"; rg -v -i --pcre2 "${C}" "$T/rmw.txt"
g '8b value fields among them (count)'
rg -c -i --pcre2 "${C}" "$T/rmw.txt"   # 8b: a count only — these rows are logic-race-scan's
# 9. Atomic increments, every one a hot-row candidate (9a); per-request "last seen" writes in auth / middleware code (9b).
g '9a atomic increments (hot rows)'
rg -n --pcre2 '(?i)\bset\s+"?(\w+)"?\s*=\s*(?:"?\w+"?\.)?"?\1"?\s*[-+]|\b(increment|decrement)\s*\(|\$inc\b|\bF\(\s*["\x27]\w+["\x27]\s*\)\s*[-+]|gorm\.Expr\(\s*["\x27]\w+\s*[-+]|\braw\(\s*["\x27\x60]\w+\s*[-+]\s*\?' "${X[@]}" . | "${NC[@]}"
g '9b per-request last-seen writes'
rg --files "${X[@]}" . | rg -i '(middleware|guard|interceptor|strateg|filter|hook|auth|session|principal)[^/]*$' | tr '\n' '\0' | xargs -0 -r rg -n -i --pcre2 '\blast_?(seen|active|activity|used|login|access(ed)?|request|ping)_?at\b|\blast(Seen|Active|Activity|Used|Login|Access|Request|Ping)(At)?\b' | "${NC[@]}"
# 10. Explicit savepoints and nested propagation (10a); an opener or savepoint-wrapping helper within 12 lines after a loop (10b).
g '10a savepoints'
rg -n --pcre2 '\bbegin_nested\(|requires_new:\s*true|Propagation\.NESTED|propagation:\s*\w*\.?NESTED|\bSAVEPOINT\s+\w|\bsavepoint\s*=\s*True|createSavepoint|\.savepoint\(' "${X[@]}" . | "${NC[@]}"
g '10b transaction or savepoint in a loop'
rg -n -A12 --pcre2 "${LOOP}" "${X[@]}" . | rg --pcre2 "^[^:]+-\d+-.*(${TXO}|${TXW}|\b(get_or_create|update_or_create|create_or_find_by|findOrCreate)\b|SaveChanges(Async)?\()" | "${NC[@]}"
g ''
exit $RC
