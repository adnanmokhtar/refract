#!/usr/bin/env bash
# data-cutover-orchestrate.sh: candidates in the data path from V1 to V2 (classes 1 to 12). Read-only; prints groups of file:line, never a finding.
# Usage: data-cutover-orchestrate.sh [v2-root] [v1-root] [migration-dir]     Leave v1-root out for solo mode (recorded V1 inventory).
# Env: PI=<pair-inventory.py> LIVE=1 RB=<runbooks dir>. The same names V2, V1 and MIG work as variables too.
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
PI=$(abs "$PI"); MIG=$(abs "$MIG"); RB="${RB:-$(dirname "$MIG")/runbooks}"; [ -n "$V1" ] && V1=$(abs "$V1"); cd "$V2" || exit 2
OUT="$(mktemp -d "${TMPDIR:-/tmp}/data-cutover.XXXXXX")"; export GIT_OPTIONAL_LOCKS=0; mkdir "$OUT/none"; : > "$OUT/stamp"
ck() { [ "$2" -lt 2 ] || echo "$1 BLOCKED (rg exit $2): the class is blocked, never 0 hits"; }
if [ -n "$V1" ]; then SIDE=(--v1="$V1" ${LIVE:+--live-v1}); else SIDE=(--v1-inventory="$MIG/v1-inventory"); fi
[ -f "$PI" ] || echo "NOT-RUN: every V1/V2 lane (no engine at $PI: pass PI=<path>); the classes that read lane rows are blocked"
python3 -I "$PI" "${SIDE[@]}" --v2=. --lanes=I-SCOPE,I-SCHEMA,I-CONF --pair-map="$MIG/pair-map.tsv" --ledger="$MIG/ledger.md" --out="$OUT/run" > "$OUT/candidates.tsv" 2> "$OUT/ledger.txt"; echo "pair-inventory exit $?: 0 ran clean · 1 candidates (not a failure) · 2/3/4 BLOCKED: read $OUT/ledger.txt (its last line prints the reason) before any row"
awk -F'\t' '$1=="CANDIDATE" && $2=="I-SCOPE" && $5=="soft_delete"' "$OUT/candidates.tsv"            # §7 rows: V1 soft-deletes, V2 does not
V1TZ=$(awk -F'\t' '$2=="timezone"{sub(/.*value=/, "", $3); print $3; exit}' "$OUT"/run/v1/I-CONF.tsv 2>/dev/null); echo "V1 timezone (I-CONF): ${V1TZ:-unread}"   # §6 compares every loader session zone with it
# The data path: backfill, sync, reconcile, loader, flag and plan files. scripts/, deploy/ and migrations/ are IN scope here.
X=(-g '!**/{node_modules,vendor,dist,build,coverage,.git}/**' -g '!**/{test,tests,spec,__tests__,__mocks__,fixtures,e2e}/**' -g '!**/*.{spec,test,e2e-spec,test-data,fixture,d}.*')
# Loader shapes anywhere; the words backfill / reconcile / cutover / checkpoint only in script, deploy and ops trees (an app
# use case named `reconcileAll`, a seed script and a schema snapshot are not the data path). Snapshots and seeds are out.
DX=(-g '!**/*snapshot*.json' -g '!**/.snapshot*' -g '!**/{seed,seeds,seeders}/**' -g '!**/seed*.{ts,js,py,sql}')
rg -l -i --pcre2 'dual[-_ ]?write|\bread_from\b|\bwrites?_owner\b|\bpgloader\b|LOAD DATABASE|data-validation\s+validate|pt-table-checksum|debezium' -g '*.{ts,js,mjs,py,rb,go,java,kt,php,sql,sh,yaml,yml,json,load,toml,conf}' "${X[@]}" "${DX[@]}" . > "$OUT/dp0.txt"; ck DP $?
rg -l -i --pcre2 'backfill|reconcil|\bcutover\b|\bcheckpoint' -g '**/{scripts,bin,deploy,ops,tools,etl,cdc,migration,migrations}/**/*.{ts,js,mjs,py,rb,go,sql,sh,yaml,yml,load,toml,conf}' "${X[@]}" "${DX[@]}" . >> "$OUT/dp0.txt"; ck DPw $?
rg --files -g '**/{backfill,backfills,reconcile,reconciliation,cutover,sync,etl,cdc,pgloader,dms}/**' -g '**/*{backfill,reconcil,cutover}*' "${X[@]}" "${DX[@]}" . >> "$OUT/dp0.txt"; sort -u "$OUT/dp0.txt" > "$OUT/dp.txt"; rg --files -g '*checkpoint*.json' "${X[@]}" . > "$OUT/cp.txt"
DPROOTS=(); while IFS= read -r f; do DPROOTS+=("$f"); done < "$OUT/dp.txt"; [ ${#DPROOTS[@]} -gt 0 ] || DPROOTS=("$OUT/none"); echo "data-path files: $(wc -l < "$OUT/dp.txt")"
RBS=("$OUT/none"); [ -d "$RB" ] && RBS=("$RB"); [ -d docs/runbooks ] && RBS+=(docs/runbooks)
say '1. Not resumable / not idempotent / not throttled: a null checkpoint or zero pause; a plain INSERT; a full-table fetch.'
rg -n -H --pcre2 '\bcheckpoint\w*\s*[:=]\s*(?:null|None|nil|false|undefined)\b|\b(?:sleep|pause|throttle|delay)\w*\s*[:=]\s*(?:0|false)\b' "${DPROOTS[@]}"; ck DC1a $?
rg -n -H -U --pcre2 '\.(?:insert|bulkCreate|insertMany|insert_many|bulk_create|executemany)\(\s*[\x27"]?\w|\bINSERT\s+INTO\b(?![^`;]{0,400}\bON\s+(?:CONFLICT|DUPLICATE\s+KEY)\b)' -g '!**/*.{yaml,yml,json,load}' "${DPROOTS[@]}"; ck DC1b $?
rg -n -H -i --pcre2 '\bSELECT\s+\*\s+FROM\s+\W?\w+\W?\s*(?:[`\x27";)]|$)|\.(?:findAll|find)\(\s*(?:\{\s*\})?\s*\)' "${DPROOTS[@]}"; ck DC1c $?
say '2. Overwrites newer: an upsert with no version / updated_at guard.'
rg -n -H -U --pcre2 'ON\s+CONFLICT\b[^;`]{0,200}DO\s+UPDATE\s+SET\b(?!\s*\$\{)(?![^;`]{0,600}\bWHERE\b)|ON\s+DUPLICATE\s+KEY\s+UPDATE\b|\.upsert\((?![^;\n]*\b(?:onlyIfOlder|ifOlder|version|updated_?[aA]t|where)\b)[^;\n]*\)\s*;' "${DPROOTS[@]}"; ck DC2 $?
say '3. Reconcile: every validator call, then the masking flags and count-only checks'
rg -n -H --pcre2 'data-validation\s+validate|pt-table-checksum\s+--?\w|\bvdiff\s+\w|reladiff\s+\w|EnableValidation' "${DPROOTS[@]}"; ck DC3a $?
rg -n -H --pcre2 '\s-cim\b|--case-insensitive-match|--hash\s+[\x27"]?\*|validate\s+column\b(?![^\n]*--(?:sum|min|max|avg|std))|--(?:sum|min|max)\s+[\x27"]?\*(?![^\n]*--wildcard-include)|pt-table-checksum\s+--?\w(?![^\n]*--float-precision)' "${DPROOTS[@]}"; ck DC3b $?
say '4. Two transforms for one row: a sync / dual-write path that spreads the mapper and then overrides a field.'
rg -n -H --pcre2 '\{\s*\.\.\.\s*(?:\w+\.)?map[A-Z]\w*\([^)]*\)\s*,\s*\w+\s*:|\*\*\s*map_\w+\([^)]*\)\s*,\s*[\x27"]\w+[\x27"]\s*:' "${DPROOTS[@]}"; ck DC4 $?
rg -n -H --pcre2 '^\s*(?:export\s+)?(?:async\s+)?(?:function|def|const)\s+(map_?[A-Z]?\w+)\b' "${DPROOTS[@]}" | sed -E 's/.*(function|def|const)[[:space:]]+([A-Za-z_]+).*/\2/' | sort | uniq -d | sed 's/^/DC4b two definitions of mapper: /'
say '5. Ids: fresh ids at load (keep the V1 id as legacy_id?) and regenerated business numbers.'
rg -n -H --pcre2 '\bid\s*:\s*(?:randomUUID|uuid\w*|ulid|nanoid|cuid\w*|uuid4)\(|\b(?:number|code|reference|ref|slug|external_?id)\s*:\s*[^,\n]*\b(?:format|generate|build|make|next)\w*\(' "${DPROOTS[@]}"; ck DC5 $?
say '6. Loader casts and session zones (pgloader, DMS); compare each zone with the V1 timezone above.'
rg -n -H -i --pcre2 'type\s+tinyint\s+to\s+boolean(?![^\n]*when\s*\(\s*=\s*1\s+precision)|\btimezone\s+to\s+\x27[^\x27]+\x27|zero-dates-to-null|"rule-action"\s*:\s*"change-data-type"' -g '*.{load,json,yaml,yml,sql}' "${DPROOTS[@]}"; ck DC6 $?
say '7. Live-rows uniqueness: V1 rules or indexes over live rows only; V2 unique keys on a soft-deleted table.'
rg -n -H --pcre2 'unique\([^\n]*whereNull\(\s*[\x27"]deleted_at|->unique\(\)->where|whereNull\(\s*[\x27"]deleted_at[\x27"]\s*\)\s*\]' -g '*.php' -g '!**/{vendor,node_modules,storage}/**' "${V1:-$OUT/none}"; ck DC7v1 $?
rg -l --pcre2 'SoftDeletable|@Filter\([^)]*deleted|@DeleteDateColumn|\bparanoid\b' -g '*.{ts,js}' "${X[@]}" . | while read -r f; do rg -n -H --pcre2 '@Unique\((?![^\n]*(?:deleted|where))|@Index\([^)\n]*unique:\s*true(?![^\n]*where)' "$f" | sed 's/^/DC7c /'; done
say '9. Explicit ids loaded with no sequence reset in the same file; a loader that turns its reset off.'
rg -n -H -i --pcre2 'reset\s+no\s+sequences' "${DPROOTS[@]}"; ck DC9a $?
rg -l --pcre2 '^\s*id\s*:\s*row\.id\b|INSERT\s+INTO\s+\w+\s*\(\s*id\b' "${DPROOTS[@]}" | while read -r f; do case "$f" in *queries*|*-wire.*|*.mapper.*|*/web/*|*/frontend/*) continue;; esac; rg -q --pcre2 'INSERT\s+INTO|\.(?:insert|upsert|insertMany|nativeInsert)\(|\bCOPY\s+\w+' "$f" || continue   # a read projection (`id: row.id` in a mapper) loads nothing
  rg -q --pcre2 'resetSequence|setval\(|RESTART\s+WITH|reset\s+sequences' "$f" && continue; N=$(rg -n --pcre2 '\.(?:insert|upsert|exec)\(|INSERT\s+INTO' "$f" | tail -1 | cut -d: -f1); L=$(awk -v s="${N:-0}" 'NR>s && /^[[:space:]]*\}\)?;?[[:space:]]*$/ {f=1; next} f && NF {print NR; exit}' "$f"); echo "DC9b $f:${L:-$N}: explicit ids loaded (last write at :$N), no sequence reset in this file: it belongs after the load"; done
say '10. Flips: write-owner flags set with a bare set (no fence); ungated read flags are read in the flag table below.'
rg -n -H --pcre2 '\.(?:set|update|enable|put)\(\s*[\x27"][\w.:-]*(?:write|writes|writer|owner|primary)\w*[\x27"]' "${DPROOTS[@]}"; ck DC10 $?
cat > "$OUT/dc.py" <<'PY'
import glob, json, os, re, sys
out, v1tz, rb = sys.argv[1], sys.argv[2], sys.argv[3:]
dp = [l.strip() for l in open(os.path.join(out, 'dp.txt')) if l.strip()]
txt = lambda p: open(p, errors='replace').read()
def rows(side, lane):
    p = os.path.join(out, 'run', side, lane + '.tsv')
    return {f[1]: f for f in (l.rstrip('\n').split('\t') for l in (open(p) if os.path.exists(p) else []) if l.startswith(lane + '\t'))}
v1, v2 = rows('v1', 'I-SCHEMA'), rows('v2', 'I-SCHEMA')
sd = {k.split(':', 1)[1] for k, f in rows('v2', 'I-SCOPE').items() if 'soft_delete=yes' in f[2]}
names = lambda t: {t, t + 's', t + 'es', re.sub(r'y$', 'ies', t)}
def sites(table, words):   # a handling line names the table within 5 lines of it, not merely somewhere in the file
    out = []
    for f in dp:
        if f.endswith('.json'): continue
        ls = txt(f).splitlines()
        for i, l in enumerate(ls, 1):
            if re.search(words, l, re.I) and not re.match(r'\s*(?:import|from|require|#|//|\*)', l) and \
               any(re.search(r'\b%s\b' % n, '\n'.join(ls[max(0, i - 6):i + 5])) for n in names(table)):
                out.append('%s:%d %s' % (f, i, l.strip()[:60]))
    return out
orph = ['%s:%d' % (f, i) for f in dp for i, l in enumerate(txt(f).splitlines(), 1) if re.search(r'[Oo]rphan\w*\(|LEFT\s+JOIN\b.*\bIS\s+NULL', l)]
for k in sorted(set(v2) - set(v1)):                                   # 7/8: constraints V2 enforces that V1 never did
    m = re.match(r'(fk|unique):(\w+)\(([^)]*)\)', k)
    if not m or 'legacy_id' in m.group(3): continue
    t, at = m.group(2), v2[k][3]
    if m.group(1) == 'fk':
        h = [s for s in sites(t, r'orphan|LEFT\s+JOIN|IS\s+NULL') if s.split(':')[0] in {o.split(':')[0] for o in orph}]
        print('DC8a %s (%s): V1 had no FK; orphan check on this table: %s · checks that exist: %s' % (k, at, '; '.join(h) or 'NONE', ', '.join(orph) or 'none'))
    else:
        h = sites(t, r'duplicat|HAVING\s+count|dedupe|uniqBy|DISTINCT\s+ON|DO\s+NOTHING|INSERT\s+IGNORE|drop_duplicates')
        print('DC8b %s (%s): V1 had no unique key; handling: %s' % (k, at, '; '.join(h) or 'NONE'))
        if t in sd and not re.search(r'where=\S', v2[k][2]): print('DC7b %s (%s): unique over ALL rows of a soft-deleted table; V1 checked live rows? (DC7v1)' % (k, at))
for f in dp:                                                          # 6: loader session zone vs the V1 zone
    for i, l in enumerate(txt(f).splitlines(), 1):
        m = re.search(r"\btimezone\s+to\s+'([^']+)'", l, re.I)
        if m and v1tz and m.group(1) != v1tz: print('DC6b %s:%d loader session zone %s, V1 wall clock %s: naive datetimes shift' % (f, i, m.group(1), v1tz))
loaded = {m for f in dp for m in re.findall(r"(?:table:\s*|\.(?:insert|upsert)\(\s*)['\"](\w+)['\"]|TABLE NAMES MATCHING\s+'(\w+)'", txt(f)) for m in m if m}
recon = {m for f in dp for m in re.findall(r'-tbls\s+\w+\.(\w+)=|table\.include\.list:\s*\w+\.(\w+)|COUNT\(\*\)[^\n]*FROM\s+(\w+)', txt(f)) for m in m if m}
print('DC3c loaded with no reconcile artifact naming the table: %s' % (', '.join(sorted(loaded - recon)) or 'none'))
for p in [f for f in dp if re.search(r'flag|cutover', f) and f.endswith(('.yaml', '.yml', '.json'))]:   # 10: flags and their gates
    blocks = []
    for i, l in enumerate(txt(p).splitlines(), 1):
        m = re.match(r'^\s{2}([\w.-]+):\s*$', l)
        if m: blocks.append([m.group(1), i, []])
        elif blocks: blocks[-1][2].append((i, l))
    for name, ln, body in blocks:
        if not re.search(r'read|write|owner', name): continue
        req = [b for b in body if re.search(r'requires|^\s*-\s', b[1])]
        joined = ' '.join(b[1] for b in req)
        miss = [w for w in (['checkpoint', 'reconcil'] if 'read' in name else ['fence']) if w not in joined]
        at = next((i for i, b in req if 'requires' in b), ln)
        print('DC10 %s:%d %s requires [%s]%s' % (p, at, name, ', '.join(b[1].strip(' -') for b in req if 'requires' not in b[1]), ('  MISSING: ' + ', '.join(miss)) if miss else ''))
for p in [f for f in dp if f.endswith(('.yaml', '.yml'))]:            # 11: a drop step shipped with a write flip
    rel = {}
    for i, l in enumerate(txt(p).splitlines(), 1):
        m = re.search(r'step:\s*([\w-]+).*release:\s*"?([\w.]+)', l)
        if m: rel.setdefault(m.group(2), []).append((m.group(1), i))
    for r, steps in rel.items():
        for n, i in steps:
            if re.search(r'write', ' '.join(s for s, _ in steps)) and re.search(r'drop|delete|decommission|truncate', n): print('DC11b %s:%d %s ships in %s with a write flip' % (p, i, n, r))
for d in rb:                                                          # 11: rollback with no reverse path / point of no return
    for p in sorted(glob.glob(os.path.join(d, '**', '*.md'), recursive=True)):
        s = txt(p); low = s.lower()
        ln = next((i for i, l in enumerate(s.splitlines(), 1) if re.search(r'roll ?back', l, re.I)), 0)
        if ln: print('DC11a %s:%d rollback · reverse path %s · point of no return %s' % (p, ln, 'yes' if re.search(r'reverse|replay\w* into v1|bidirectional', low) else 'NO', 'yes' if 'point of no return' in low else 'NO'))
for p in [l.strip() for l in open(os.path.join(out, 'cp.txt')) if l.strip()]:   # 12: mapping version at the checkpoint vs now
    try: c = json.loads(txt(p))
    except ValueError: continue
    key = os.path.basename(p).split('.')[0]
    src = [f for f in dp if re.search(r'checkpoint_?[Kk]ey\s*[:=]\s*[\'"]%s[\'"]' % re.escape(key), txt(f))]
    now = [int(n) for f in src for t in re.findall(r'MAPPING_VERSION\s*=\s*(\d+)|mapping_?[Vv]ersion\s*[:=]\s*(\d+)', txt(f)) for n in t if n]
    cur = max(now) if now else 1
    if c.get('last_id') and c.get('mapping_version', 1) != cur:
        print('DC12 %s:1 checkpoint at mapping v%s, last_id %s, started %s; %s is at v%s: resumes without a re-backfill?' % (p, c.get('mapping_version'), c['last_id'], c.get('started_at'), ', '.join(src), cur))
PY
say 'Joins: each line starts with its class (DC1 is class 1); an arrow, NONE or MISSING is the part to read'
python3 -I "$OUT/dc.py" "$OUT" "$V1TZ" "${RBS[@]}"
for R in "$V1" .; do [ -n "$R" ] && find "$R" -newer "$OUT/stamp" -type f -not -path '*/node_modules/*' | head -3; done; echo "write check done (empty = nothing written)"
echo "run folder: $OUT"
