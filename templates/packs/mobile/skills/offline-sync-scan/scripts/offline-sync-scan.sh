#!/usr/bin/env bash
# offline-sync-scan.sh [root]: queue durability, replay identity, order, conflicts, identity bleed and reachability
# Every row is a candidate, never a finding. The number that opens a group is the class (§) in SKILL.md.
# An rg error on stderr means that search did not run: count it NOT-RUN, never zero hits. Reads only. bash 3.2 and later.
cd "${1:-.}" 2>/dev/null || { echo "NOT-RUN: no such folder: $1" >&2; exit 2; }
command -v rg >/dev/null 2>&1 || { echo "NOT-RUN: ripgrep (rg) is not installed. Nothing was searched: read the files with the questions in SKILL.md."; exit 2; }

# Mobile roots: RN/Expo package.json dirs, Flutter pubspec dirs, Android modules, Xcode project dirs; nested roots folded.
ROOTS=()
while IFS= read -r d; do ROOTS+=("$d"); done < <(
  { rg -l --pcre2 '"(?:react-native|expo)"\s*:' -g 'package.json' -g '!**/node_modules/**' .
    rg -l --pcre2 '^\s+sdk:\s*flutter\b' -g 'pubspec.yaml' -g '!**/.dart_tool/**' .
    rg --files -g '**/src/main/AndroidManifest.xml' -g '!**/{build,node_modules,.gradle}/**' . | sed 's#/src/main/AndroidManifest\.xml$#/x#'
    rg --files -g '**/*.xcodeproj/project.pbxproj' -g '!**/{Pods,node_modules,DerivedData}/**' . | sed 's#/[^/]*\.xcodeproj/project\.pbxproj$#/x#'
  } | while IFS= read -r f; do dirname "$f"; done | sort -u | awk 'p != "" && index($0, p "/") == 1 { next } { print; p = $0 }')
[ ${#ROOTS[@]} -gt 0 ] || { echo 'no mobile project marker: every class N/A (no mobile surface)'; exit 0; }
printf 'root %s\n' "${ROOTS[@]}"
# Never shipped in a release build: deps, build output, tests, debug source sets, generated code, docs.
X=(-g '!**/{node_modules,Pods,build,.gradle,.dart_tool,.expo,DerivedData,dist,vendor,.cxx}/**' -g '!**/src/{test,androidTest,debug}/**'
   -g '!**/{test,tests,__tests__,__mocks__,mocks,fixtures,__fixtures__,testdata,e2e,integration_test,.maestro,docs,ai}/**'
   -g '!**/*{Tests,UITests}/**' -g '!**/*.{test,spec,stories}.*' -g '!**/*_test.dart' -g '!**/*.{g,freezed,mocks}.dart' -g '!**/app_localizations*.dart' -g '!**/*.{md,mdx,lock,snap,map}')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(//|/\*|\*(\s|/|$)|#(?!\{)|<!--)')
JS=(-g '*.{js,jsx,ts,tsx}'); KT=(-g '*.{kt,java}'); DA=(-g '*.dart'); SW=(-g '*.swift'); MF=(-g 'AndroidManifest.xml')
SRC=(-g '*.{js,jsx,ts,tsx,kt,java,dart,swift,m,mm}')
IROOTS=(); for r in "${ROOTS[@]}"; do { [ -d "$r/ios" ] || rg --files -g '**/*.xcodeproj/project.pbxproj' "$r" | rg -q . || rg -q --pcre2 '"expo"\s*:' -g 'package.json' "$r"; } && IROOTS+=("$r"); done

# 0. Version gates and the stores each root can persist to; Atlas Device Sync (end of life 2025-09-30) in use.
echo '# 0 Version gates and the stores each root can persist to; Atlas Device Sync (end of life 2025-09-30) in use.'
rg -n --pcre2 '"(?:react-native|expo|@tanstack/(?:react-query|react-query-persist-client|query-[\w-]+-persister)|@react-native-community/netinfo|redux-persist|zustand|@redux-offline/redux-offline|axios-retry|react-native-mmkv|@react-native-async-storage/async-storage|expo-sqlite|@op-engineering/op-sqlite|@nozbe/watermelondb|realm|@realm/react|@apollo/client)"\s*:' -g 'package.json' "${X[@]}" "${ROOTS[@]}"
rg -n --pcre2 '^\s+(?:drift|isar\w*|hive\w*|sqflite\w*|objectbox|shared_preferences|connectivity_plus|internet_connection_checker\w*|dio_smart_retry|realm|powersync|brick_\w+):\s' -g 'pubspec.yaml' "${ROOTS[@]}"
rg -n --pcre2 'androidx\.(?:room|work|datastore)|io\.realm|realm-kotlin|\bGRDB\b|\bRealmSwift\b' -g '*.{gradle,kts,toml}' -g '{Podfile,Package.swift}' "${X[@]}" "${ROOTS[@]}"
rg -n --pcre2 '\b(?:flexibleSync|FlexibleSyncConfiguration|SyncConfiguration|syncSession|AppConfiguration)\b' "${SRC[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"

# 1. Queue durability. 1a a queue declared as an in-memory collection, and queue classes with no durable store in the file;
echo '# 1 Queue durability. 1a a queue declared as an in-memory collection, and queue classes with no durable store in t'
#    1b TanStack persistence with no resume or no mutation defaults, and paused mutations with no persister;
#    1c a durable write not awaited before the acknowledgement (JS, Dart); 1d roots with a queue and no drain trigger.
Q='(?:outbox|pending_?(?:ops|operations|mutations|writes|requests|actions|changes|uploads)|(?:sync|offline|retry|mutation|upload|write|request)_?queue)'
QD="(?i)(?:\b(?:const|let|var|val|final|static)\s+(?:[\w<>?,\[\]]+\s+)*_?\w*$Q\w*\s*(?::[^=\n]+)?=\s*(?:\[\s*\]|(?:const\s+)?<[^>]*>\s*\[\]|(?:mutable|array)ListOf\b|ArrayDeque\b|LinkedList\b|ConcurrentLinkedQueue\b|mutableStateListOf\b|new\s+(?:Array|Map|Set)\b|ListQueue\b|Queue<)|\b$Q\w*\s*:\s*\[\s*\]\s*[,}])"
rg -n --pcre2 "$QD" "${SRC[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
DS='\w*Dao\b|AsyncStorage|MMKV|SQLite|sqlite|op-sqlite|WatermelonDB|@nozbe|Realm|@Entity|@Dao|RoomDatabase|DataStore|NSPersistentContainer|NSManagedObject|@Model\b|ModelContext|GRDB|\bHive\b|\bBox<|Isar|drift|sqflite|ObjectBox|persistQueryClient|PersistQueryClientProvider|persistReducer|\bpersist\(|SharedPreferences|UserDefaults|FileManager|writeAsString|FileSystem'
rg -l -i --pcre2 "\bclass\s+\w*$Q\w*\b" "${SRC[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do rg -q --pcre2 "$DS" "$f" || echo "1a no durable store in $f"; done
for r in "${ROOTS[@]}"; do
  if rg -q --pcre2 '\b(?:PersistQueryClientProvider|persistQueryClient(?:Restore)?)\b' "${JS[@]}" "${X[@]}" "$r"; then
    rg -q 'resumePausedMutations' "${JS[@]}" "${X[@]}" "$r" || echo "1b $r: persisted query client, no resumePausedMutations"
    rg -q 'setMutationDefaults' "${JS[@]}" "${X[@]}" "$r" || echo "1b $r: persisted query client, no setMutationDefaults (restored mutations have no mutationFn)"
  elif rg -q --pcre2 "networkMode:\s*['\"](?:offlineFirst|always)|onlineManager\." "${JS[@]}" "${X[@]}" "$r" && rg -q 'useMutation' "${JS[@]}" "${X[@]}" "$r"; then echo "1b $r: paused mutations, no persister"; fi; done
rg -l -i --pcre2 "$Q" "${JS[@]}" "${DA[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do rg -H -n --pcre2 '^\s*(?!await\b|return\b|yield\b|unawaited\()(?:this\.|_|\w+\.)+(?:setItem|mergeItem|multiSet|runAsync|execAsync|put|putAll|add|addAll|writeTxn|insert|save)\((?!.*\bawait\b).*\);' "$f" | rg -v --pcre2 '\.(?:push|add|addAll)\(\w+\);$|\b(?:list|items|_?\w*[qQ]ueue|_?\w*[oO]utbox|_?\w*[pP]ending\w*)\.(?:add|addAll|push)\(' ; done
for r in "${ROOTS[@]}"; do rg -q --pcre2 "$QD|(?i)\bclass\s+\w*$Q\w*\b" "${SRC[@]}" "${X[@]}" "$r" || continue
  rg -l --pcre2 'NetInfo\.addEventListener|useNetInfo|onlineManager\.|AppState\.addEventListener|onConnectivityChanged|registerNetworkCallback|NWPathMonitor|\bdoWork\b|BGTaskScheduler|defineTask|executeTask|onStatusChange' "${SRC[@]}" "${X[@]}" "$r" |
    while IFS= read -r f; do rg -q -i --pcre2 '\b(?:drain|flush|replay|resend|resumePausedMutations|processQueue|sync\w*|upload\w*|doWork)\s*\(' "$f" && echo "$f"; done | rg -q . || echo "1d $r: a queue and no drain trigger outside the screen that fills it"; done

# 2. Replay identity. 2a files that retry or queue a POST/PATCH and carry no idempotency key; 2b a key minted on the
echo '# 2 Replay identity. 2a files that retry or queue a POST/PATCH and carry no idempotency key; 2b a key minted on th'
#    send line (a new key per attempt); 2c a retry with no backoff or one that retries every method.
PO='\.(?:post|patch)\(|@(?:POST|PATCH)\b|method:\s*["\x27](?:POST|PATCH)|httpMethod\s*=\s*"(?:POST|PATCH)"'
IK='(?i)idempotency[-_]?key|x-idempotency|x-request-id|client_?mutation_?id|request_?id|operation_?id|dedupe_?key'
rg -l -i --pcre2 "axios-?retry|\bretry(?:When|Count|Policy|Condition|Interceptor)?\s*[:(=]|\bretries\s*[:=]|setBackoffCriteria|dio_smart_retry|$Q" "${SRC[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do
  rg -q --pcre2 "$PO" "$f" && ! rg -q --pcre2 "$IK" "$f" && echo "2a POST/PATCH retried or queued, no idempotency key: $f"; done
rg -n --pcre2 '(?i:idempotency[-_]?key|x-idempotency)["\x27]?\s*[:=,]\s*(?:await\s+)?(?:uuid(?:v4)?\(|v4\(|(?:crypto\.)?randomUUID\(|nanoid\(|ulid\(|(?:const\s+)?Uuid\(\)\.v4\(|UUID\(\)\.uuidString|UUID\.randomUUID\()' "${SRC[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
rg -n -U --pcre2 '\baxiosRetry\(\s*\w+\s*,\s*\{(?![^}]*\bretryDelay\b)[^}]*\}|\bretryCondition:\s*\(\s*\w*\s*\)\s*=>\s*true\b' "${JS[@]}" "${X[@]}" "${ROOTS[@]}"

# 3. Ordering and poison. 3a a drain that skips a failed row; 3c a drain defined with no attempt ceiling or terminal state;
echo '# 3 Ordering and poison. 3a a drain that skips a failed row; 3c a drain defined with no attempt ceiling or termina'
#    3d temporary ids in queue files; 3b a queue drained in parallel; 3e a persisted store versioned with no migrate.
QF=$(rg -l -i --pcre2 "$Q|\bdrain\w*\s*\(|\bflush\w*\s*\(" "${SRC[@]}" "${X[@]}" "${ROOTS[@]}")
[ -z "$QF" ] || printf '%s\n' "$QF" | while IFS= read -r f; do
  rg -H -n -U --pcre2 '\bcatch\b[^{\n]*\{(?=(?:[^{}]|\{[^{}]*\})*?\bcontinue\b)' "$f"
  rg -q -i --pcre2 '(?:\b(?:function|fun|func|def|async)\s+|\bvoid\s+(?=\w+\s*\([^)]*\)[^;{]*\{)|Future<\w*>\s+|\b(?:const|let|val)\s+)(?:drain|flush|replay|resend|processQueue|sync(?:All|Pending))(?!\w*(?-i:On[A-Z]))\w*\s*[(=]' "$f" &&
    ! rg -q -i --pcre2 'attempts?\b|retry_?count|retries|max_?attempts|dead_?letter|\bfailed\b|poison|give_?up' "$f" && echo "3c drain with no attempt ceiling or terminal state: $f"
  rg -H -n --pcre2 '\b(?:temp|tmp|local|optimistic)_?[iI]d\b|["\x27](?:temp|tmp|local)[-_:]' "$f"; done
rg -n -i --pcre2 "(?:Promise\.all(?:Settled)?|Future\.wait|awaitAll)\s*\(\s*(?:this\.|_)?\w*$Q\w*\s*\.\s*map\b|\b\w*$Q\w*\s*\.\s*(?:forEach\(\s*async\b|map\s*\{\s*async\b)" "${SRC[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
rg -l --pcre2 '\b(?:persist|persistReducer)\s*[(<]' "${JS[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do rg -q --pcre2 '\bversion\s*:' "$f" && ! rg -q --pcre2 '\bmigrate\s*[:(]' "$f" && echo "3e persisted store versioned with no migrate: $f"; done

# 4. Conflict policy. 4a optimistic cache writes with no rollback; 4b no cancelQueries before the optimistic write;
echo '# 4 Conflict policy. 4a optimistic cache writes with no rollback; 4b no cancelQueries before the optimistic write;'
#    4c a full-object PUT with no precondition; 4d the device clock stamped onto a record or compared as the authority.
rg -l --pcre2 '\bonMutate\s*[:(]' "${JS[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do rg -q --pcre2 '\bonError\s*[:(]|\bonSettled\s*[:(]' "$f" || echo "4a onMutate with no onError/onSettled: $f"
  rg -q 'setQueryData' "$f" && ! rg -q 'cancelQueries' "$f" && echo "4b optimistic setQueryData with no cancelQueries: $f"; done
rg -l 'updateQueryData' "${JS[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do rg -q '\.undo\(\)' "$f" || echo "4a RTK updateQueryData with no undo(): $f"; done
rg -l --pcre2 '@PUT\b|\b(?:api|client|http|dio|axios|instance|service|\w+Api|\w+Client)\.put\(|method:\s*["\x27]PUT|httpMethod\s*=\s*"PUT"' "${SRC[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do
  rg -H -n -i --pcre2 'if-match|if-unmodified-since|\betag\b|expected_?version|\brevision\b|\b_rev\b' "$f" | "${NC[@]}" | rg -q . || rg -H -n --pcre2 '@PUT\b|\.put\(|method:\s*["\x27]PUT|httpMethod\s*=\s*"PUT"' "$f"; done
rg -n --pcre2 '\b(?:updated|modified|changed|edited|lastModified|lastWrite)_?(?:At|On|Time|Ts)?\s*[:=]\s*(?:Date\.now\(\)|new Date\(\)|DateTime\.now\(\)|Date\(\)|System\.currentTimeMillis\(\)|Instant\.now\(\)|Clock\.System\.now\(\)|LocalDateTime\.now\(\))|\.(?:updated|modified)_?[aA]t\w*\s*(?:\.isAfter\(|\.isBefore\(|\.compareTo\(|[<>]=?\s*\w)' "${SRC[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"

# 5. Identity bleed. 5a logout functions missing a wipe category the root uses (push tokens are mobile-lifecycle-scan § 6);
echo '# 5 Identity bleed. 5a logout functions missing a wipe category the root uses (push tokens are mobile-lifecycle-sc'
#    5b iOS-shipping roots that write the Keychain with no file that wipes it behind a first-launch marker.
for r in "${ROOTS[@]}"; do N=()
  rg -q --pcre2 '"(?:@tanstack/react-query|@apollo/client|swr|urql)"\s*:' -g 'package.json' "$r" && N+=('query-cache~\.clear\(\)|clearStore|resetStore|removeQueries|resetQueries|cache\.reset')
  rg -q --pcre2 '\bpersist(?:Reducer|QueryClient)?\s*[(<]|PersistQueryClientProvider' "${JS[@]}" "${X[@]}" "$r" && N+=('persisted-state~purge\(|clearStorage\(|persistor\.|AsyncStorage\.clear|clearAll\(|removeClient|\.clear\(\)')
  rg -q -i --pcre2 'expo-sqlite|op-sqlite|watermelondb|\brealm\b|^\s+(?:drift|sqflite|isar|hive|objectbox):|androidx\.room|RoomDatabase|NSPersistentContainer|ModelContainer|\bGRDB\b' -g 'package.json' -g 'pubspec.yaml' -g '*.{gradle,kts,swift}' "${X[@]}" "$r" && N+=('local-db~(?i)clearAllTables|deleteDatabase|DELETE\s+FROM|drop(?:Database|Table)|deleteAll|unsafeResetDatabase|delete\w*FromDisk|\.clear\(|truncate|destroy|deleteRealm')
  rg -q --pcre2 "$QD|(?i)\bclass\s+\w*$Q\w*\b" "${SRC[@]}" "${X[@]}" "$r" && N+=("outbox~(?i)$Q|outbox|queue|pending")
  rg -q --pcre2 'androidx\.work|BGTaskScheduler|expo-background-task|^\s+workmanager:' -g 'package.json' -g 'pubspec.yaml' -g '*.{gradle,kts,swift}' "${X[@]}" "$r" && N+=('scheduled-work~cancelAll\w*|unregister(?:All)?Tasks?\w*|cancel(?:All)?TaskRequest|cancelUniqueWork')
  rg -q --pcre2 'react-native-webview|^\s+(?:webview_flutter|flutter_inappwebview):|\bWKWebView\b|android\.webkit\.WebView' -g 'package.json' -g 'pubspec.yaml' -g '*.{kt,java,swift}' "${X[@]}" "$r" && N+=('web-cookies~removeAllCookies|clearCookies|CookieManager|WKWebsiteDataStore')
  [ ${#N[@]} -eq 0 ] || rg -l -i --pcre2 '\b(?:fun|func|function|Future<void>|const|def|void)\s+(?:log_?out|sign_?out)\b|\b(?:log_?out|sign_?out)\s*[:=]\s*(?:async\s*)?\(' "${SRC[@]}" "${X[@]}" "$r" | while IFS= read -r f; do m=""
    for n in "${N[@]}"; do rg -q --pcre2 "${n#*~}" "$f" || m="$m ${n%%~*}"; done; [ -z "$m" ] || echo "5a $f: logout wipes no$m"; done
  case " ${IROOTS[*]} " in *" $r "*) ;; *) continue ;; esac
  rg -q --pcre2 '\bSecItemAdd\b|KeychainWrapper|KeychainAccess|FlutterSecureStorage|flutter_secure_storage|SecureStore\.setItemAsync|setGenericPassword|setInternetCredentials' "${SRC[@]}" "${X[@]}" "$r" &&
    ! { rg -l -i --pcre2 'first_?(?:launch|run)|has_?(?:launched|run)|fresh_?install|\bis_?first' "${SRC[@]}" "${X[@]}" "$r" | while IFS= read -r f; do
          rg -q --pcre2 'deleteAll\(|SecItemDelete|reset(?:Generic|Internet)(?:Password|Credentials)|deleteItemAsync|removeAll\w*\(' "$f" && echo "$f"; done | rg -q .; } && echo "5b $r: Keychain written, no wipe on a fresh install"; done

# 6. Reachability as truth. 6a NetInfo isConnected with no isInternetReachable in the file; 6b connectivity_plus gating a
echo '# 6 Reachability as truth. 6a NetInfo isConnected with no isInternetReachable in the file; 6b connectivity_plus ga'
#    request; 6c native reachability preflights; 6d a reconnect handler that refetches or resyncs everything.
rg -l --pcre2 '\bisConnected\b' "${JS[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do rg -q 'isInternetReachable' "$f" || rg -H -n --pcre2 '\bisConnected\b' "$f" | "${NC[@]}"; done
rg -n --pcre2 'ConnectivityResult\.none|\bcheckConnectivity\(\)' "${DA[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
rg -n --pcre2 '\bSCNetworkReachability\w*|\bReachability\(\)|\bactiveNetworkInfo\b|\bisConnectedOrConnecting\b' "${KT[@]}" "${SW[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
rg -l --pcre2 'NetInfo\.addEventListener|onlineManager\.(?:subscribe|setEventListener)|onConnectivityChanged|registerNetworkCallback|pathUpdateHandler|onStatusChange' "${SRC[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do
  rg -H -n --pcre2 '\b(?:invalidateQueries|refetchQueries|resetQueries)\(\s*\)|\b(?:full|complete)(?:Re)?[sS]ync\(|\b(?:resync|refetch|reload)All\(' "$f"; done
