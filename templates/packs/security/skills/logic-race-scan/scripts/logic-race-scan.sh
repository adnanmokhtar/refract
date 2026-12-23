#!/usr/bin/env bash
# logic-race-scan: prints candidate lines per group. A hit is a candidate to read, never a finding.
# Usage: bash logic-race-scan.sh [root]    (default: the current directory)
# The last line lists the groups that ran and found nothing. NOT-RUN = that lane was not searched.
cd "${1:-.}" || exit 2
command -v rg >/dev/null 2>&1 || { echo "NOT-RUN: every group. ripgrep (rg) is not installed; search by hand from the skill page."; exit 3; }
echo x | command rg -q --pcre2 x 2>/dev/null || { echo "NOT-RUN: every group. This rg has no PCRE2 support; search by hand from the skill page."; exit 3; }
_g=setup
h() { _g="$1"; printf '\n== %s  %s\n' "$1" "$2"; }
rg() { command rg "$@"; local r=$?; [ "$r" -le 1 ] || echo "NOT-RUN: $_g (rg exit $r; its error is above, hits shown are partial)" >&3; return "$r"; }

{ exec 3>&1
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/dist/**' -g '!**/build/**' -g '!**/.next/**' -g '!**/target/**' -g '!**/*.min.js' -g '!**/*.{md,lock,map,svg}')
# Never a production path: tests, mocks, fixtures, snapshots, JSON data (i18n catalogs, audit dumps), ai/.
# Every grep takes it except 13c and 13d, which read the tests on purpose.
T=(-g '!**/{test,tests,__tests__,spec,e2e,__mocks__,mocks,fixtures,__fixtures__,__snapshots__,testdata}/**' -g '!**/*.{spec,test,e2e-spec,mock,stories}.*' -g '!**/{*_test,*_spec,test_*}.*' -g '!**/*.snap' -g '!**/*.json' -g '!ai/**')
# Route registration, every stack: decorators, router calls, Django/Rails/Laravel route files, Go muxes.
ROUTE='@(Get|Post|Put|Patch|Delete|All)\(|@\w+\.(route|get|post|put|patch|delete|api_route)\s*\(|@(Get|Post|Put|Patch|Delete|Request)Mapping\b|\b\w*(router|app|bp|blueprint|server|fastify)\.(get|post|put|patch|delete|all|route|api_route)\s*\(|\b(re_)?path\s*\(\s*r?["\x27]|@(api_view|action)\s*\(|\.(GET|POST|PUT|PATCH|DELETE|Handle|HandleFunc|Get|Post|Put|Patch|Delete)\s*\(\s*"(/|(GET|POST|PUT|PATCH|DELETE) /)|^\s*(get|post|put|patch|delete|match|resources?)\s+[:"\x27]|Route::(get|post|put|patch|delete|any|match|resource|apiResource)\s*\('
# Server-owned fields a client must never choose.
F='(unit_?|base_?|sale_?|list_?|sub_?)?(price|amount|total|discount|fee|tax|shipping|cost|balance|credits?)(_?(cents|minor|amount|price|percent|pct|rate|value|fee|cost))?|percent_?off|currency|role|roles|is_?admin|is_?staff|plan|tier|tenant_?id|org_?id|owner_?id|user_?id|status|state|quantity|qty'
# Counters whose value a race or a lost update corrupts.
C='balance|credits?|stock|quantity|qty|points|uses|use_?count|used_?count|usage_?count|redemptions?|remaining|seats|quota|inventory|available|votes?'

# 1. Surface map — files ranked by value vocabulary. Read the top of this list first.
h 1 'files ranked by value words: read the top first'
rg -c -i '(price|amount|total|discount|coupon|voucher|promo|gift_?card|balance|wallet|credit|points|reward|referral|quota|quantity|qty|stock|seat|refund|withdraw|payout|transfer|redeem|invit|vote|approv|subscription|trial)' "${X[@]}" "${T[@]}" . | sort -t: -k2 -nr | head -40

# 2. Server-owned values read from the request (§1, §3, §13). Excludes the authenticated principal (req.user…).
h 2a 'server-owned values read from the request'
rg -n -i --pcre2 "\b(req|request|ctx\.request|params|body|payload|input|dto|(c|ctx|r)\.(FormValue|PostForm|Query|DefaultQuery|Param|QueryParam|FormParam))\b(?![.\-]>?(user|auth|session|principal)\b)[\w.\[\]\"'?>(:\$-]{0,40}?\b(?:get_?)?($F)\b" "${X[@]}" "${T[@]}" .
h 2b 'server-owned values destructured from the request'
rg -n -i --pcre2 "\{[^}]*\b($F)\b[^}]*\}\s*=\s*(await\s+)?(req|request|ctx\.request|c\.req)\b" "${X[@]}" "${T[@]}" .

# 3. Request schemas that ACCEPT a server-owned field (§1, §2). 3a: -B2 shows the validators above each field, in
#    request-shaped files and handlers only (RQ): unanchored, every response and view schema's `status:` / `role:`
#    printed (13,808 lines on a real monorepo; 1,475 with RQ). 3b ranks ALL schema files, so a request model kept
#    elsewhere (FastAPI `schemas.py`) still surfaces there; read 3b's top files that RQ left out.
RQ=(-g '*{[Rr]equest,[Ii]nput,[Bb]ody,[Cc]ommand,[Dd]to,DTO,[Ff]orm,[Pp]ayload,[Pp]arams,[Ss]erializer,[Cc]ontroller,views,routes,[Hh]andler}*' -g '**/{dto,dtos,requests,inputs,forms,serializers,controllers}/**')
S='\b(class|interface|type|record|struct)\s+\w*(Dto|DTO|Request|Req|Input|Payload|Command|Body|Params|Form|Schema|Serializer)\b|\((BaseModel|Schema|\w*Serializer|\w*Form)\)|extends FormRequest|->validate\(\s*\[|\.permit\(|z\.object\(|Joi\.object\('
SF="^\s*(?:(?:public|private|protected|readonly|final|val|var|declare|@\w+(?:\([^)]*\))?)\s+)*(?:[\w<>\[\],.?]+\s+)?\\\$?($F)[?!]?\s*[:=;]|[\"']($F)[\"']\s*(=>|:)|permit\([^)]*:($F)\b|json:\"($F)[,\"]"
h 3a 'request schemas that accept a server-owned field'
rg -l0 --pcre2 "$S" "${RQ[@]}" "${X[@]}" "${T[@]}" . | xargs -0 -r rg -n -i --pcre2 -B2 "$SF"
h 3b 'all schema files, ranked by server-owned fields'
rg -l0 --pcre2 "$S" "${X[@]}" "${T[@]}" . | xargs -0 -r rg -c -i --pcre2 "$SF" | sort -t: -k2 -nr

# 4. Numbers that go out of range (§2): money stored in a binary float — a type position (column, ORM type,
#    declaration), never the word in a comment; request values coerced to numbers; narrow ints; then 4d, a
#    ceiling checked one requested line at a time — `min(req.qty, line.returnable)`, `if (line.qty > cap)`.
M='price|amount|total|sub_?total|balance|cost|fee|tax|discount|credit|payout|refund'
h 4a 'money in a binary float'
rg -n -i --pcre2 "^(?!\s*(?://|#|\*|/\*|--))[^\n]*?(?:\b\w*($M)\w*\b[\"'\x60]?\s*[:=\s]\s*(?:[\w.]*\(\s*)?(?:\w+\.)?(?:double precision|float[48]?|float32|float64|real|double|FloatField|Float)\b|\b(?:double|float|float32|float64|Float|Double)\s+\w*($M)|\b(?:type|columnType)\s*:\s*[\"'](?:double(?: precision)?|float[48]?|real)[\"']|\bColumn\(\s*[\"'](?:double(?: precision)?|float[48]?|real)[\"'])" "${X[@]}" "${T[@]}" .
h 4b 'request values turned into numbers'
rg -n --pcre2 '\b(parseInt|parseFloat|Number|float|int|Decimal|BigDecimal|Integer\.parseInt|Double\.parseDouble|strconv\.(Atoi|ParseInt|ParseFloat)|intval|floatval)\s*\([^)\n]*\b(req|request|params|query|body|input|payload)\b|\b(params|request)\b[^\n]*\.(to_i|to_f|to_d)\b' "${X[@]}" "${T[@]}" .
h 4c 'narrow integers for counts and money'
rg -n -i --pcre2 '\b(int16|int32|uint16|uint32|smallint|tinyint|(?-i:INTEGER))\b[^\n]{0,40}\b\w*(quantity|qty|count|balance|amount|points|credits?|stock|total)|\b\w*(quantity|qty|count|balance|amount|points|credits?|stock|total)\w*\b[^\n]{0,40}\b(int16|int32|uint16|uint32|smallint|tinyint|(?-i:INTEGER))\b' "${X[@]}" "${T[@]}" .
Q='quantity|qty|count|units|amount'
W='returnable|refundable|available|remaining|left|outstanding|max\w*|limit|ceiling|cap'
h 4d 'a ceiling checked one requested line at a time'
rg -n -i --pcre2 "\b(?:Math\.)?min\s*\([^)\n]*\b\w+\.\w*(?:$Q)\w*\b[^)\n]*\b\w*(?:$W)\w*|\b\w+\.\w*(?:$Q)\w*\s*>=?\s*[\w.]*\b\w*(?:$W)\w*|\b\w*(?:$W)\w*\s*<=?\s*\w+\.\w*(?:$Q)\b" "${X[@]}" "${T[@]}" .
#    4e: an idempotency or ledger key built from a request line's fields — repeated lines share one key, so the ledger
#    replays the second leg while the document keeps every line (§2, the repeated-line shape at the ledger).
h 4e 'an idempotency key built from a request line'
rg -n --pcre2 "(?i:idempotency_?key|idem_?key|dedupe?_?key|operation_?key)[\"']?\s*[:=]\s*(?:\x60[^\x60\n]*\\$\{\s*|f[\"'][^\"'\n]*\{\s*|[^;\n]*[+,(]\s*)(?:line|item|row|l|receipt|piece|entry|it|ln|li)\.(?:product_?[Ii]d|key|sku_?[Ii]d|variant_?[Ii]d|item_?[Ii]d|id)\b" "${X[@]}" "${T[@]}" .

# 5. State transitions (§3): every write of a literal state, then where any precondition lives.
#    A file in 5a with no line in 5b is read first; a file in both still needs each write checked.
h 5a 'writes of a literal state'
rg -n --pcre2 '\b(?i:status|state|stage|phase)["\x27]?\s*(?:(?<![=!<>])=(?![=>~])|:|=>)\s*(["\x27][A-Za-z_]+["\x27]|:[a-z_]+\b|[A-Z]\w*\.[A-Z_]+\b|Status[A-Z]\w*)|\bset(Status|State|Stage)\(\s*(["\x27]|[A-Z]\w*\.[A-Z_]+)' "${X[@]}" "${T[@]}" .
h 5b 'where a state precondition lives (5a files missing here first)'
rg -n -i --pcre2 '\bwhere\b[^\n;{]*\b(status|state)\b\s*(=|in\b)|\bwhere\b\s*:?\s*\{[^}]*\b(status|state)\b\s*:|\b(filter|find_by|findOne\w*|findFirst|update_all|updateMany|nativeUpdate)\s*\([^)]*\b(status|state)\b\s*[=:]|\b(status|state)\b\s*(===?|!==?|==|!=|<>|not in|in)\s*[\[(\x27":\w]|get(Status|State)\(\)\s*(==|!=|\.equals)|can_?transition|transition_?to|may_\w+\?|aasm|state_machine|statesman|FSMField|@transition|xstate|createMachine|looplab/fsm|StateMachine' "${X[@]}" "${T[@]}" .

# 6. Side effects that must happen once (§4) — provider calls, credit grants, paid sends, webhook consumers —
#    then the idempotency evidence. A file in the first two with no line in the third has none.
h 6a 'side effects that must happen once'
rg -n -i --pcre2 '\b(charges|paymentIntents|refunds|transfers|payouts|invoices|checkout\.sessions)\.(create|capture|confirm|send)\b|\b(charge|capture|refund|payout|transfer|withdraw|disburse|issue_?(credit|refund)|grant_?credits?|add_?credits?|credit_?account|send_?sms|send_?otp)\w*\s*\(' "${X[@]}" "${T[@]}" .
h 6b 'webhook and callback routes'
rg -n --pcre2 "$ROUTE" "${X[@]}" "${T[@]}" . | rg -i 'webhook|callback|notify|ipn|hook'
h 6c 'idempotency evidence'
rg -n -i 'idempoten|dedup|processed_?events|event_?id.*unique|unique.*event_?id' "${X[@]}" "${T[@]}" .

# 7. Read-modify-write on a counter (§5): loaded, changed in memory, written back — `x.bal -= n`,
#    `{ bal: x.bal - n }`, `setBal(getBal() - n)`. 7b is the unit-of-work form: a counter assigned on a loaded
#    entity (`wallet.balance = next`, `em.assign(wallet, { balance })`) and flushed later.
K='balance|credits?|stock|quantity|qty|points|redemptions?|remaining|seats|quota|use_?count|used_?count|usage_?count'
h 7a 'read, change in memory, write back'
rg -n -i --pcre2 "(\.|->)\s*($C)\s*([-+]=|\+\+|--)|\b(?<g>$C)[\"']?\s*(:|=>|=)\s*\\\$?\w+(\.|->)\k<g>\s*[-+]|\bset(?<s>$C)\s*\([^)]*get\k<s>\(\)\s*[-+.]" "${X[@]}" "${T[@]}" .
h 7b 'a counter assigned on a loaded entity'
rg -n -i --pcre2 "\b(?:em|manager|entityManager|repo\w*|this\.\w+|Object)\.(?:assign|merge)\(\s*[\w.]+\s*,\s*\{[^}]*\b\w*(?:$K)(?:_?cents)?\s*:|^(?!\s*(?://|#|\*))[^\n]*?\b(?!this\.)[a-z]\w*\.\w*(?:$K)(?:_?cents)?\s*=(?![=>])" "${X[@]}" "${T[@]}" .

# 8. Check-then-act (§5, §6): a guard on a value a later statement changes; a code or token checked unused;
#    8c, a debit that clamps at zero instead of refusing — the shape that turns a §5 race into free usage.
h 8a 'a guard on a value a later statement changes'
rg -n -i --pcre2 "\b(if|unless|when|guard)\b[^\n]*\b($C|limit|max_?\w+)\b[^\n]*[<>]" "${X[@]}" "${T[@]}" .
h 8b 'a code or token checked unused'
rg -n -i --pcre2 '\b(if|unless|when|guard)\b[^\n]*(\b(redeemed\w*|consumed\w*|used_?at|is_?used|max_?uses|use_?count|times_?used|claimed_?at|accepted_?at)\b|\b\w*(coupon|voucher|promo|invite|invitation|token|code|gift_?card|reward|referral|otp)\w*(\.|->)(used|accepted|claimed|redeemed|valid|active)\b)' "${X[@]}" "${T[@]}" .
h 8c 'a debit that stops at zero instead of refusing'
rg -n -i --pcre2 "\b(?:Math\.)?max\s*\(\s*0\s*,[^)\n]*\b\w*(?:$C)\w*[^)\n]*-|\bGREATEST\s*\(\s*0\s*,[^)\n]*-|\b\w*(?:$C)\w*\s*[-+]\s*[\w.]+\s*<\s*0\s*\?|\bcoerceAtLeast\(\s*0\s*\)" "${X[@]}" "${T[@]}" .

# 9. Atomic evidence (§5–§7): locks, version guards, conditional updates, upserts. The set difference
#    against 7, 8 and 10 is the candidate list — a guard file with no line here has no primitive.
h 9 'atomic evidence: locks, versions, conditional updates (7, 8, 10 minus 9 is the work list)'
rg -n -i --pcre2 '\bfor update\b|forUpdate\(|lockForUpdate|select_for_update|with_for_update|with_lock|\.lock\(|\block\.find|PESSIMISTIC_WRITE|\blockMode\s*:|@Lock\(|setLock\(|LOCK\.UPDATE|clause\.Locking|@Version\b|\bversion\s*:\s*true\b|lock_version|on conflict|on duplicate key|insert ignore|onConflict|orIgnore|insertOrIgnore|createOrFirst|create_or_find_by|\bupsert|\bnativeUpdate\(|\braw\(\s*["\x27\x60][^"\x27\x60]*[-+]\s*\?|\b(decrement|increment)\s*\(|\$inc\b|\bF\(["\x27]|gorm\.Expr|update_all|updateMany|serializable|pg_advisory|get_lock\(|\bsetnx\b|(?-i:\bNX\b)|redlock' "${X[@]}" "${T[@]}" .

# 10. Find-or-create and exists-then-insert (§7), then the unique constraints that would make them safe.
h 10a 'find-or-create, exists-then-insert'
rg -n -i --pcre2 '\b(findOrCreate|find_or_create_by|find_or_initialize_by|get_or_create|update_or_create|firstOrCreate|firstOrNew|updateOrCreate|FirstOrCreate|FirstOrInit)\b|\b(if|unless)\b[^\n]*\b(exists?(?!\w*Sync)\w*|existing\w*|already\w*|has_?(voted|claimed|redeemed|applied))\b|\b(ErrRecordNotFound|ErrNoRows|DoesNotExist|RecordNotFound|NoResultException|EmptyResultDataAccessException|ModelNotFoundException)\b' "${X[@]}" "${T[@]}" .
h 10b 'unique constraints'
rg -n -i '\bunique\b|@@unique|UniqueConstraint|unique_together|uniqueIndex|uniqueConstraints' "${X[@]}" "${T[@]}" .

# 11. State that lives in one process (§8), then how many processes there are — replicas, autoscaler
#     bounds (HPA, KEDA), workers per host, and jobs in flight per worker.
h 11a 'state kept in one process'
rg -n --pcre2 '^(export\s+)?(const|let|var)\s+\w+\s*(:\s*[^=]+)?=\s*(new\s+(Map|Set|LRUCache|NodeCache)\b|\{\s*\}\s*;?\s*$)|^[A-Z_][A-Z0-9_]*\s*(:\s*[^=]+)?=\s*(\{\}|dict\(\)|defaultdict\(|TTLCache\(|LRUCache\()|^var\s+\w+\s*=\s*map\[|@(functools\.)?lru_cache|\bsync\.Map\b|rate\.NewLimiter|ConcurrentHashMap|Caffeine\.newBuilder|Bucket\.builder\(|MemoryStore|memory://|:memory_store|ThrottlerModule\.forRoot|\brateLimit\s*\(|\bslowDown\s*\(|Rack::Attack|RateLimiter::(for|attempt|hit)|throttle:' "${X[@]}" "${T[@]}" .
h 11b 'how many processes run'
rg -n --pcre2 '^\s*(replicas|minReplicas|maxReplicas|minReplicaCount|maxReplicaCount|instances|desired_count|min_size|numReplicas|replica_count)\s*[:=]\s*["\x27]?([2-9]|\d{2,}|max|-1)\b|exec_mode\s*[:=]\s*["\x27]cluster|--(workers|concurrency)[ =]+\d|^\s*workers\s*[=(]|^\s*workers\s+\S|\b(WEB|WORKERS?|QUEUE|JOBS?|CELERYD?)_CONCURRENCY\b|^\s*concurrency\s*:|cluster\.fork\(|HorizontalPodAutoscaler|ScaledObject|pm\.max_children' "${X[@]}" "${T[@]}" .

# 12. Abuse-prone business actions (§9), then every limiter attachment. A route in the first with no
#     limiter on its chain is the candidate.
h 12a 'routes open to guessing or costing money'
rg -n --pcre2 "$ROUTE" "${X[@]}" "${T[@]}" . | rg -i 'otp|verif|2fa|mfa|totp|coupon|voucher|promo|gift|redeem|invit|sms|resend|referr|reward|forgot|reset|balance|apply'
h 12b 'limiters'
rg -n -i --pcre2 '\b(rate_?limit\w*|throttle\w*|slow_?down|limiter|RateLimiter|Bucket4j|Rack::Attack|ratelimit\w*|SkipThrottle)\b' "${X[@]}" "${T[@]}" .

# 13. The authorization matrix (§15): rows (routes), enforcement points (guards, policies, and custom guard
#     decorators such as @RequirePermission or @Roles), proof (role tests), test-side guard bypasses.
h 13a 'every route'
rg -n --pcre2 "$ROUTE" "${X[@]}" "${T[@]}" .
h 13b 'guards and policies'
rg -n --pcre2 '@(\w*(Permission|Role|Guard|Grant|Polic(y|ies)|Abilit(y|ies))\w*|Require[A-Z]\w*|Scopes|Public|AllowAnonymous|PreAuthorize|PostAuthorize|Secured|RolesAllowed|PermitAll|DenyAll|login_required|permission_required|user_passes_test|staff_member_required|Authorized?)\s*\(|permission_classes|IsAuthenticated|IsAdminUser|Depends\(\s*\w*(auth|user|admin|role|perm)\w*|before_action\s+:\w*(auth|login|admin|role|require)\w*|\bauthorize[!(\s]|policy_scope|\bcan\?|Gate::(allows|denies|authorize)|->can\(|->authorize\(|middleware\(\s*\[?\s*["\x27](auth|can:|role:|permission:|verified|subscribed)|requireAuth|requireRole|isAuthenticated|hasRole|hasAuthority|hasPermission|RequireRole|casbin|\.Enforce\(' "${X[@]}" "${T[@]}" .
h 13c 'tests that sign in as a role'
rg -n --pcre2 'actingAs\(|force_authenticate\(|force_login\(|@WithMockUser|@WithUserDetails|\.with\(\s*(user|jwt|oauth2Login)\(|\bsign_in\b|login_as\(|\b(tokenFor|loginAs|asUser|asAdmin|authAs|authHeader)\w*\(' "${X[@]}" .
h 13d 'tests that stub the guard'
rg -n --pcre2 'overrideGuard\(|overrideProvider\([^)]*(Guard|Policy)|dependency_overrides\[[^\]]*(perm|role|admin|require)|skip_authorization|skip_before_action\s+:\w*(auth|authorize)|withoutMiddleware\(' "${X[@]}" .

# 14. Account state on the auth path (§11): every file that admits a principal — strategy, guard, principal
#     loader, login, refresh, session, the user/membership entity — with its count of account-state reads.
#     A 0 admits a principal without consulting its state; read it first. Then entitlement reads (§10).
h 14a 'files that admit a principal, with their count of account-state reads (read the zeros first)'
rg --files "${X[@]}" "${T[@]}" . | rg -i '(strateg|guard|principal|login|sign_?in|refresh|session|authenticat|current_?user|passport|membership|(user|member|account)s?[._-](entity|model|orm|schema))[^/]*$' | tr '\n' '\0' | xargs -0 -r rg -c --include-zero -i --pcre2 '\b(deleted_?at|is_?active|active|is_?enabled|is_?disabled|suspended\w*|banned\w*|deactivated\w*|disabled_?at|locked_?(at|until)|account_?status|soft_?delete\w*|SoftDeletes|paranoid|discard(ed)?_at)\b'
h 14b 'subscription and plan reads'
rg -n -i --pcre2 '\b(trial_?ends?_?at|trial_?expires?\w*|current_?period_?end|subscription_?(status|state|ends?_?at)|plan_?expires?\w*|grace_?period\w*|is_?(pro|premium|paid|subscribed)|has_?active_?subscription|entitle\w*|plan|tier)\b\s*(===?|!==?|==|!=|<|>|\))' "${X[@]}" "${T[@]}" .

# 15. Gates in the UI (§12) — comparisons, gate components (<Can>, <…Gate>, <…Guard>) and permission hooks —
#     then the server-side entitlement checks they must be mirrored by.
h 15a 'gates in the UI'
rg -n -i --pcre2 '\b(is_?pro|is_?premium|is_?paid|has_?feature|can_?use\w*|feature_?flags?|plan|tier|entitlements?|max_?seats|seat_?limit|is_?admin|role)\b\s*(===?|!==?|\.includes|&&)|(?-i:<(Can|[A-Z]\w*Gate|[A-Z]\w*Guard|Protected[A-Z]\w*)\b|\buse(Can|Permissions?|Entitlements?|Abilit(y|ies)|FeatureFlags?|Feature|HasRole|Roles?)\s*\()|v-if="[^"]*\b(plan|role|admin|can|feature|pro)|\*ngIf="[^"]*\b(plan|role|admin|can|feature|pro)|\{#if [^}]*\b(plan|role|admin|can|feature|pro)|\{%-?\s*if [^%]*\b(plan|role|admin|pro|premium|feature|perm)|<%-?\s*if [^%]*\b(plan|role|admin|pro|premium|can)|@can\(' \
  -g '*.{tsx,jsx,vue,svelte,html,erb,twig}' -g '*.blade.php' "${X[@]}" "${T[@]}" .
h 15b 'entitlement checks on the server'
rg -n -i --pcre2 '\b(entitle\w*|has_?feature|feature_?enabled|is_?feature_?enabled|can_?use\w*|plan_?limit\w*|max_?(seats|projects|users|members)|seat_?limit|quota\w*|usage_?limit\w*|requires?_?plan|subscribed)\b|\b(plan|tier)\b\s*(===?|!==?|==|!=|in\b)' -g '!*.{tsx,jsx,vue,svelte,html,erb,twig}' "${X[@]}" "${T[@]}" .

# 16. Privilege grants and account-takeover flows (§13, §14) — including the routes that act on ANOTHER
#     member (password, status, restore) and the ones that mint a credential — then the re-auth markers.
h 16a 'routes that grant, mint or change credentials'
rg -n --pcre2 "$ROUTE" "${X[@]}" "${T[@]}" . | rg -i 'password|email|phone|2fa|mfa|totp|otp|recovery|backup|passkey|webauthn|api[_-]?key|token|secret|role|member|owner|invite|profile|settings|/me\b|restore|activat|resume|suspend|status'
h 16b 're-authentication markers'
rg -n -i --pcre2 '\b(current_?password|old_?password|password_?confirmation|confirm_?password|verify_?password|re_?auth\w*|step_?up\w*|sudo_?mode|recent(ly)?_?(login|auth)\w*|fresh_?(login|auth)|requires?_?fresh|auth_?time)\b' "${X[@]}" "${T[@]}" .
} | awk '/^rg [A-Za-z0-9]+ exit [01]$/{next} /^== /{if(t!="")z=z" "id; t=$0; id=$2; next} $0==""&&t!=""{next} {if(t!=""){print "\n" t; t=""} print} END{if(t!="")z=z" "id; print "\nRan, no hits:" (z==""?" none":z)}'
