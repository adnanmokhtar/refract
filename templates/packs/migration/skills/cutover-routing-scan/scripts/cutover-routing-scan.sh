#!/usr/bin/env bash
# cutover-routing-scan.sh: candidates in facade, session, mirror and V1-runtime config (classes 1 to 4). Read-only; prints groups of file:line, never a finding.
# Usage: cutover-routing-scan.sh [v2-root] [v1-root] [migration-dir]     Leave v1-root out for solo mode (recorded V1 inventory).
# Env: PI=<pair-inventory.py> LIVE=1. The same names V2, V1 and MIG work as variables too.
# Exit: 0 ran, 2 bad root, 3 ripgrep missing or built without PCRE2. Bash 3.2. A BLOCKED or NOT-RUN line means nobody looked at that class.
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
HERE="$(cd "$(dirname "$0")" && pwd)"
rg --pcre2-version >/dev/null 2>&1 || { echo "NOT-RUN: every group (ripgrep with PCRE2 is not installed). Search by hand with the page's class list."; exit 3; }
rg() { command rg --sort path "$@"; }   # stable order, so two runs compare
say() { printf '\n== %s\n' "$1"; }
PI="${PI:-$HERE/../../paired-inventory/scripts/pair-inventory.py}"; V2="${1:-${V2:-.}}"; V1="${2:-${V1:-}}"; MIG="${3:-${MIG:-$V2/ai/migration}}"
abs() { (cd "$(dirname "$1")" 2>/dev/null && printf '%s/%s\n' "$(pwd)" "$(basename "$1")") || printf '%s\n' "$1"; }
PI=$(abs "$PI"); MIG=$(abs "$MIG"); [ -n "$V1" ] && V1=$(abs "$V1"); cd "$V2" || exit 2
OUT="$(mktemp -d "${TMPDIR:-/tmp}/cutover-routing.XXXXXX")"; export GIT_OPTIONAL_LOCKS=0; mkdir "$OUT/none"; : > "$OUT/stamp"
ck() { [ "$2" -lt 2 ] || echo "$1 BLOCKED (rg exit $2): the class is blocked, never 0 hits"; }
if [ -n "$V1" ]; then SIDE=(--v1="$V1" ${LIVE:+--live-v1}); else SIDE=(--v1-inventory="$MIG/v1-inventory"); fi
[ -f "$PI" ] || echo "NOT-RUN: every V1/V2 lane (no engine at $PI: pass PI=<path>); the classes that read lane rows are blocked"
python3 -I "$PI" "${SIDE[@]}" --v2=. --lanes=I-ROUTES --pair-map="$MIG/pair-map.tsv" --ledger="$MIG/ledger.md" --out="$OUT/run" > "$OUT/candidates.tsv" 2> "$OUT/ledger.txt"; RX=$?; echo "pair-inventory exit $RX (I-ROUTES: the V1 paths each façade rule must cover; 1 = candidates, 2/3/4 = BLOCKED, the ledger's last line says why)"; grep -q '^  I-ROUTES .*blocked' "$OUT/ledger.txt" && echo "CR1 N/A (I-ROUTES blocked: the V1 paths a façade must cover are unread: fix the join first)"
V1ROOTS=("${V1:-$OUT/none}")
X=(-g '!**/{node_modules,vendor,dist,build,coverage,.git}/**' -g '!**/{test,tests,spec,__tests__,__mocks__,fixtures,e2e}/**' -g '!**/*.{spec,test,e2e-spec,test-data,fixture,d}.*' -g '!**/*.md')
say '0. The routing surface: façade, mesh, ingress and framework rewrite files; the shadow environments; V1 runtime manifests.'
rg -l --pcre2 '^\s*location\s|kind:\s*(?:VirtualService|HTTPRoute|Ingress|IngressRoute)\b|request_mirror_policies|"ReverseProxy"|\basync\s+rewrites\s*\(|aws_lb_listener_rule|\bmirror\s+/' -g '*.{conf,yaml,yml,json,js,mjs,ts,tf,toml}' "${X[@]}" . > "$OUT/facade.txt"; ck CR0a $?
rg --files -g '*shadow*' -g '*mirror*' -g '*dark*' "${X[@]}" . > "$OUT/shadow.txt"; ck CR0b $?
rg -l --pcre2 'php\s+artisan|\bartisan\b|bin/rails|manage\.py|\bv1[-_]|\blegacy[-_]' -g '*.{yaml,yml,json,tf}' "${X[@]}" . > "$OUT/v1infra.txt"; ck CR0c $?
rg -l -i --pcre2 'cookie|csrf|xsrf' -g '*.{ts,js,mjs}' "${X[@]}" . > "$OUT/cookie.txt"; ck CR0d $?
rg --files -g '*flag*.{yaml,yml}' -g '**/flags/**/*.{yaml,yml}' "${X[@]}" . > "$OUT/flags.txt"; ck CR0e $?
wc -l "$OUT/facade.txt" "$OUT/shadow.txt" "$OUT/v1infra.txt" | sed '$d'
say '2. Session and CSRF on both halves: cookie name, domain, path, SameSite, serialisation; the CSRF cookie and header names.'
rg -n -H --pcre2 "[\x27\"](?:cookie|domain|path|same_site|driver|serialization|encrypt)[\x27\"]\s*=>" -g '**/config/session.php' "${V1ROOTS[@]}"; ck CR2a $?
rg -n -H --pcre2 'xsrf(?:Cookie|Header)Name|X-XSRF-TOKEN|XSRF-TOKEN|VerifyCsrfToken|validateCsrfTokens\(|csrf_token\(\)' -g '*.{js,ts,php}' -g '!**/{vendor,node_modules,public,storage}/**' "${V1ROOTS[@]}"; ck CR2b $?
rg -n -H --pcre2 '^\s*(?:name\s*:\s*[\x27"][\w-]*(?:sess|sid|token|auth)[\w-]*[\x27"]|(?:domain|sameSite)\s*:\s*[\x27"][^\x27"]+[\x27"])|\b(?:csrf|xsrf)\w*\s*[:=]\s*\{|cookie\s*:\s*[\x27"][\w-]+[\x27"]\s*,\s*header\s*:|\bJWT_(?:SECRET|PUBLIC_KEY)\b|\bAPP_KEY\b' -g '*.{ts,js,mjs}' "${X[@]}" .; ck CR2c $?
cat > "$OUT/cr.py" <<'PY'
import glob, os, re, sys
out, mig = sys.argv[1], sys.argv[2]
rd = lambda p: open(p, errors='replace').read() if os.path.exists(p) else ''
lines = lambda f: [l.strip() for l in open(os.path.join(out, f)) if l.strip()] if os.path.exists(os.path.join(out, f)) else []
led = rd(os.path.join(mig, 'ledger.md'))
state = dict(re.findall(r'feature:\s*([\w-]+)\s*\n\s*state:\s*([\w-]+)', led))
flags = ' '.join(rd(p) for p in lines('flags.txt'))
owner = {f: v for f, v in re.findall(r'([\w-]+)\.writes?_owner:\s*\n\s*value:\s*(\w+)', flags)}
v1r = [l.split('\t')[1] for l in rd(os.path.join(out, 'run', 'v1', 'I-ROUTES.tsv')).splitlines() if l.startswith('I-ROUTES\t')]
print('ledger: ' + ', '.join('%s=%s%s' % (f, s, '(writes %s)' % owner[f] if f in owner else '') for f, s in sorted(state.items())))
side = lambda s: 'v2' if re.search(r'v2|next|new', s) else 'v1' if re.search(r'v1|legacy|old|portal', s) else '?'
quiet = []
for p in lines('facade.txt'):                                   # 1. nginx: every location, its match type and the side per method
    s = rd(p)
    if not re.search(r'^\s*location\s', s, re.M): continue
    if not re.search(r'^\s*proxy_pass\s', s, re.M) or not re.search(r'v1|legacy|old|portal|supabase', ' '.join(re.findall(r'(?:upstream|proxy_pass)\s+\S+', s)), re.I):
        print('CR1 N/A %s: serves an app (try_files / local routes, no V1 upstream) — not a strangler façade' % p); continue
    ups = {n: side(n + b) for n, b in re.findall(r'upstream\s+(\w+)\s*\{([^}]*)\}', s)}
    maps = {}
    for var, body in re.findall(r'map\s+\$request_method\s+\$(\w+)\s*\{([^}]*)\}', s):
        maps[var] = {k: ups.get(v, side(v)) for k, v in re.findall(r'(\w+)\s+(\w+);', body)}
    for i, l in enumerate(s.splitlines(), 1):
        m = re.match(r'\s*location\s+(=|\^~|~\*?)?\s*(/\S*)\s*\{(.*)', l)
        if not m: continue
        rest = m.group(3) + ' '.join(s.splitlines()[i:i + 4])
        t = re.search(r'proxy_pass\s+https?://\$?(\w+)', rest)
        tgt = t.group(1) if t else ''
        how = ', '.join('%s→%s' % kv for kv in sorted(maps[tgt].items())) if tgt in maps else (ups.get(tgt) or side(tgt) if tgt else 'local')
        seg = (re.findall(r'^/api/([\w-]+)', m.group(2)) or re.findall(r'^/([\w-]+)', m.group(2)) or [''])[0]
        st = state.get(seg, '-')
        deeper = sorted({k for k in v1r if re.match(r'\w+ %s/\S' % re.escape(m.group(2).rstrip('/')), k)}) if m.group(1) == '=' else []
        warn = []
        if deeper: warn.append('EXACT match: %d V1 sub-paths fall through to the next location (%s)' % (len(deeper), '; '.join(deeper[:3])))
        if st in ('V2-canary', 'V2-shadow', 'In-progress') and owner.get(seg) != 'v2' and how == 'v2': warn.append('every method → V2 while the ledger keeps writes on V1 (state %s, writes %s)' % (st, owner.get(seg, 'unset')))
        if st == 'V2-only' and 'v1' in how: warn.append('V2-only in the ledger, yet some methods → V1')
        if st == '-' and not warn: quiet.append('%s:%d' % (p, i)); continue
        print('CR1 %s:%d location %s%s → %s · ledger %s%s' % (p, i, (m.group(1) + ' ') if m.group(1) else '', m.group(2), how, st, ('  ' + ' | '.join(warn)) if warn else ''))
print('CR1 %d façade rules name no ledger feature (catch-alls, assets, health): %s' % (len(quiet), ', '.join(quiet[:6])))
for p in sorted(set(lines('facade.txt') + lines('shadow.txt'))):            # 3. mirrors: the method each mirrored match admits
    s = rd(p).splitlines()
    for i, l in enumerate(s, 1):
        if re.match(r'\s*mirror\s*:', l) or re.search(r'request_mirror_policies|^\s*mirror\s+/', l):
            blk = '\n'.join(s[max(0, i - 12):i])
            mt = blk.rfind('match')
            meth = re.findall(r'method:\s*\{\s*(?:exact|regex):\s*"?([\w|^$]+)', blk[mt:] if mt >= 0 else blk)
            ln = i - 12 + blk[:mt].count('\n') + 2 if mt >= 0 else i
            ok = meth and all(re.fullmatch(r'\^?\(?(?:GET|HEAD)(?:\|(?:GET|HEAD))*\)?\$?', x) for x in meth)
            print('CR3 %s:%d mirror admits %s%s' % (p, max(ln, 1), ','.join(meth) or 'EVERY method', '' if ok else '  ← writes are mirrored: the shadow must be side-effect-isolated (blocker when not)'))
EFF = r'MAIL|SMTP|SMS|PSP|PAY|STRIPE|WEBHOOK|QUEUE|KAFKA|BROKER|AMQP|SQS|SNS|S3|BUCKET|SFTP|PUSH|FCM|APNS|SLACK|PARTNER'
SAFE = r'sandbox|mailpit|mailhog|wiremock|stub|mock|fake|shadow|localhost|127\.0\.0\.1|\bfalse\b|disabled|\bnull\b|\bnone\b|\btest\b|sink|blackhole|devnull'
for p in lines('shadow.txt'):                                  # 3. the shadow's outbound effects: production targets?
    for i, l in enumerate(rd(p).splitlines(), 1):
        m = re.match(r'\s*-?\s*(?:name:\s*)?([A-Z0-9_]*(?:%s)[A-Z0-9_]*)\s*[=:]\s*(?:value:\s*)?"?([^"\n]*)' % EFF, l)
        if m and not re.search(SAFE, m.group(2), re.I): print('CR3 %s:%d %s=%s  ← an outbound effect the shadow reaches for real' % (p, i, m.group(1), m.group(2)))
v1s = '\n'.join(rd(p) for p in [os.path.join(sys.argv[3], 'config', 'session.php')]) if sys.argv[3] else ''
v2c = {p: rd(p) for p in lines('cookie.txt')}
def v1cfg(k):
    m = re.search(r"'%s'\s*=>\s*(?:env\(\s*'\w+'\s*,\s*)?'([^']*)'" % k, v1s); return m.group(1) if m else None
for k, v2k in (('cookie', 'name'), ('domain', 'domain'), ('path', 'path'), ('same_site', 'sameSite')):   # 2. the shared session cookie
    a = v1cfg(k)
    for p, s in v2c.items():
        for i, l in enumerate(s.splitlines(), 1):
            m = re.match(r"\s*%s\s*:\s*'([^']*)'" % v2k, l)
            if a and m and re.search(r'(?i)session', s) and m.group(1).lower() != a.lower(): print('CR2 %s:%d %s %r vs V1 %r (config/session.php)  ← differ on the shared cookie' % (p, i, v2k, m.group(1), a))
v1js = '\n'.join(rd(p) for p in glob.glob(os.path.join(sys.argv[3], 'resources', '**', '*.js'), recursive=True)) if sys.argv[3] else ''
xc = (re.findall(r"xsrfCookieName\s*=\s*'([^']+)'", v1js) or ['XSRF-TOKEN'])[0]; xh = (re.findall(r"xsrfHeaderName\s*=\s*'([^']+)'", v1js) or ['X-XSRF-TOKEN'])[0]
for p, s in v2c.items():                                       # 2. CSRF cookie and header V2 expects vs what V1 clients send
    for i, l in enumerate(s.splitlines(), 1):
        m = re.search(r"cookie\s*:\s*'([^']+)'\s*,\s*header\s*:\s*'([^']+)'", l)
        if m and sys.argv[3] and (m.group(1) != xc or m.group(2).lower() != xh.lower()): print('CR2 %s:%d CSRF %s / %s vs V1 clients %s / %s  ← differ' % (p, i, m.group(1), m.group(2), xc, xh))
if not sys.argv[3]: print('CR2 V1 side blocked (no V1 tree): the session and CSRF rows are Unconfirmed-solo')
cold = [f for f, s in state.items() if s not in ('V2-only', 'deprecated', 'V1-deleted')]
for p in lines('v1infra.txt'):                                 # 4. V1 runtime scaled to 0 / suspended while V1 still owns features
    for i, l in enumerate(rd(p).splitlines(), 1):
        if re.match(r'\s*(?:replicas:\s*0\b|suspend:\s*true\b|min_?[Ss]ize\s*[:=]\s*0\b|desired_?[Cc]ount\s*[:=]\s*0\b)', l):
            print('CR4 %s:%d %s  ← V1 cold while V1 still owns: %s' % (p, i, l.strip(), ', '.join(sorted(cold)) or 'nothing'))
for f, a in re.findall(r'([\w-]+\.(?:read_from|writes?_owner)):[^\n]*\n(?:[^\n]*\n){0,2}?\s*allowed:\s*\[([^\]]*)\]', flags):
    if 'v1' not in a: print('CR4 flag %s allows [%s]: no one-step way back to V1' % (f, a))
PY
say 'Joins: each line starts with its class (CR1 is class 1); an arrow, NONE or MISSING is the part to read'
python3 -I "$OUT/cr.py" "$OUT" "$MIG" "$V1"
for R in "$V1" .; do [ -n "$R" ] && find "$R" -newer "$OUT/stamp" -type f -not -path '*/node_modules/*' | head -3; done; echo "write check done (empty = nothing written)"
echo "run folder: $OUT"
