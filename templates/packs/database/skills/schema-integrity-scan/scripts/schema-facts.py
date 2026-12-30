# Reads every schema source under the root and prints the constraint facts of each table (class numbers match the page).
import os, re, subprocess, sys


def git_walk(root, **kw):
    """os.walk without the folders git ignores under root (backups, other checkouts, tool output), as rg does.
    .claude, ai and docs are read even when a project keeps them out of git; no git: every folder is read."""
    skip = set()
    try:
        r = subprocess.run(['git', '-C', root, 'ls-files', '--others', '--ignored', '--exclude-standard', '--directory', '-z'],
                           capture_output=True, timeout=60, env=dict(os.environ, GIT_OPTIONAL_LOCKS='0'))
        if r.returncode == 0:
            skip = set(os.path.normpath(os.path.join(root, x)) for x in r.stdout.decode('utf-8', 'replace').split('\0')
                       if x.endswith('/') and x != './' and x.split('/')[0] not in ('.claude', 'ai', 'docs'))
    except (OSError, subprocess.SubprocessError):
        pass
    for dp, dns, fns in os.walk(root, **kw):
        dns[:] = [d for d in dns if os.path.normpath(os.path.join(dp, d)) not in skip]
        yield dp, dns, fns
R = sys.argv[1] if len(sys.argv) > 1 else '.'
SKIP = {'node_modules','vendor','dist','build','target','.git','.venv','coverage','test','tests','__tests__','spec','e2e','__mocks__','mocks','fixtures','__fixtures__','testdata','.next','.claude','tmp'}
SQ = os.environ.get('SCHEMA_SQL') or ''; COV = re.findall(r'(?m)^-- schema-map covers (.+)$', open(SQ, encoding='utf-8').read()) if SQ else []
I = r'[\\"`\[]*(?:\w+[\\"`\]]*\.[\\"`\[]*)?(\w+)[\\"`\]]*'
RF = r'\s*(?:\([^)]*\))?(?:[^,;]*?(\bon\s+delete\s+(\w+(?:\s+(?:null|default|action))?)))?'   # past the referenced columns to ON DELETE
def bal(s, i):
    d = 0
    for j in range(i, len(s)):
        d += (s[j] == '(') - (s[j] == ')')
        if not d: return j
    return len(s) - 1
def ecols(q): return [x.lower() for x in re.findall(r'[a-z_]\w*', re.sub(r'\b\w+\s*\(', '(', re.sub(r'::\s*\w+(?:\s+(?:varying|precision))?', '', re.sub(r"'[^']*'", '', q))), re.I) if x.lower() not in ('null', 'true', 'false', 'and', 'or', 'not', 'is', 'nulls', 'distinct')]
def split(s):
    out, d, cur = [], 0, ''
    for ch in s:
        d += (ch == '(') - (ch == ')')
        if ch == ',' and d == 0: out.append(cur); cur = ''
        else: cur += ch
    return out + [cur]
def names(s): return [re.match(r'[\\"`\[]*(\w*)', q.strip()).group(1).lower() for q in split(s) if q.strip()]
col, fks, uq, chk, raws, softuq = {}, {}, {}, {}, [], set()      # col[(t,c)] = [type, notnull, default, at]; fks[name] = (t, cols, parent, on delete, at)
ORIG = {}                                                         # (table, column) -> the name as written
def setcol(t, c, spec, at):
    ORIG[(t.lower(), c.lower())] = c
    m = re.match(r'(?is)\s*((?:double\s+precision\b|character\s+varying\b|timestamp(?:\s*\(\d\))?(?:\s+with(?:out)?\s+time\s+zone)?\b|[\w.]+)(?:\s*\([^)]*\))?(?:\s*\[\])?)(.*)', spec)
    if m: col[(t.lower(), c.lower())] = [m.group(1).lower(), bool(re.search(r'(?i)\bnot\s+null\b|\bprimary\s+key\b', m.group(2))), (re.search(r'(?i)\bdefault\s+(\S+)|\b(generated\b[^,]*identity|auto_?increment)\b', m.group(2)) or [None])[0], at]
    if re.search(r'(?i)\bunique\b|\bprimary\s+key\b', spec): uq.setdefault(t.lower(), []).append([c.lower()])
    if re.search(r'(?i)\bcheck\s*\(', spec): chk.setdefault(t.lower(), set()).add(c.lower())
    r = re.search(r'(?is)\breferences\s+' + I + RF, spec)
    if r: fks['%s_%s_fkey' % (t.lower(), c.lower())] = (t.lower(), [c.lower()], r.group(1).lower(), (r.group(3) or '').lower(), at)
files = sorted(os.path.join(dp, f) for dp, dns, fns in git_walk(R) for f in fns if not dns.__setitem__(slice(None), [d for d in dns if d not in SKIP])
               and re.search(r'\.(sql|prisma|ts|js|mjs|py|rb|php|java|kt|go|cs)$', f) and not re.search(r'\.(spec|test|e2e-spec|mock|stories)\.', f)) + [SQ][:bool(SQ)]
for p in files:
    t = open(p, encoding='utf-8', errors='replace').read().replace('\\"', '"'); rel = SQ if p == SQ else os.path.relpath(p, R).replace(os.sep, "/")
    def ln(pos):                                                                  # H0's `-- @src file:line` markers name the origin
        k = t.rfind('-- @src ', 0, pos) if p == SQ else -1
        if k < 0: return '%s:%d' % (rel, t.count('\n', 0, pos) + 1)
        e = t.find('\n', k); f, _, l = t[k + 8:e].rpartition(':'); return '%s:%d' % (f, int(l) + t.count('\n', e + 1, pos))
    if any(rel == c or c.endswith('/') and rel.startswith(c) for c in COV): continue        # H0's map holds this file's DDL
    if p != SQ and not re.search(r'(?i)migrat|(^|/)(scripts?|seeds?|seeders?|ai|docs?)/', rel):        # raw SQL in code: §9 needs it
        for m in re.finditer(r'(?is)\b(?:from|join)\s+' + I + r'\b(?!\s*\()', t):
            if re.match(r'\s*(\*|//|#|--)', t[t.rfind('\n', 0, m.start()) + 1:m.start()]): continue
            w = re.split(r';|["\'`]\s*[+),;]', t[m.start():m.start() + 700])[0]
            if re.search(r'(?i)\b(select|update|delete|where)\b', t[max(0, m.start() - 400):m.start() + 200]): raws.append((m.group(1).lower(), w, ln(m.start())))
    if p.endswith('.prisma'):
        pg = re.search(r'provider\s*=\s*"postgresql"', t)
        for mm in re.finditer(r'(?ms)^model\s+(\w+)\s*\{(.*?)^\}', t):
            b = mm.group(2); tb = (re.search(r'@@map\("(\w+)"\)', b) or mm).group(1).lower()
            fm = {f.group(1): (re.search(r'@map\("(\w+)"\)', f.group(2)) or [None, f.group(1)])[1].lower() for f in re.finditer(r'(?m)^\s*(\w+)\s+\w+\??([^\n]*)', b)}
            for f in re.finditer(r'(?m)^\s*(\w+)\s+(\w+)(\??)([^\n]*)', b):
                n, ty, opt, rest = f.group(1), f.group(2), f.group(3), f.group(4)
                if n.startswith('@@') or re.match(r'[A-Z]', ty) and ty not in ('String','Int','BigInt','Float','Decimal','DateTime','Boolean','Json','Bytes'): continue
                if ty == 'DateTime' and pg and 'Timestamptz' not in rest: ty = 'timestamp(3)'
                ORIG[(tb, fm[n])] = (re.search(r'@map\("(\w+)"\)', rest) or [None, n])[1]
                col[(tb, fm[n])] = [ty.lower(), not opt, (re.search(r'@default\(([^)]*\)?)\)', rest) or [None, None])[1], ln(mm.start(2) + f.start())]
                if re.search(r'@(unique|id)\b', rest): uq.setdefault(tb, []).append([fm[n]])
            for f in re.finditer(r'(?m)^\s*\w+\s+(\w+)\??\s+@relation\(([^)]*fields:\s*\[([^\]]*)\][^)]*)\)', b):
                fks['%s#%d' % (tb, len(fks))] = (tb, [fm.get(x, x.lower()) for x in re.findall(r'\w+', f.group(3))], f.group(1).lower(), (re.search(r'onDelete:\s*(\w+)', f.group(2)) or [None, ''])[1].lower(), ln(mm.start(2) + f.start()))
            for f in re.finditer(r'@@(unique|id)\(\s*(?:fields:\s*)?\[([^\]]*)\]', b): uq.setdefault(tb, []).append([fm.get(x, x.lower()) for x in re.findall(r'\w+', f.group(2))])
        continue
    if p.endswith('schema.rb'):                                                                       # Rails db/schema.rb (Prisma above, Django below)
        for m in re.finditer(r'(?s)create_table "(\w+)"([^\n]*)\n(.*?)\n  end\b', t):
            tb = m.group(1).lower(); idt = re.search(r'id: :(\w+)', m.group(2))
            col[(tb, 'id')] = [idt.group(1) if idt else 'bigint', True, None, ln(m.start())]
            for f in re.finditer(r't\.(\w+)\s+"(\w+)"([^\n]*)', m.group(3)):
                if f.group(1) != 'index': col[(tb, f.group(2).lower())] = [f.group(1).replace('datetime', 'datetime(rails)'), 'null: false' in f.group(3), (re.search(r'default: ([^,\n]+)', f.group(3)) or [None, None])[1], ln(m.start(3) + f.start())]
            for f in re.finditer(r't\.index \[([^\]]*)\][^\n]*unique: true', m.group(3)): uq.setdefault(tb, []).append(re.findall(r'"(\w+)"', f.group(1)))
        for m in re.finditer(r'add_foreign_key "(\w+)", "(\w+)"([^\n]*)', t):
            c = re.search(r'column: "(\w+)"', m.group(3)); od = re.search(r'on_delete: :(\w+)', m.group(3))
            fks['%s#%d' % (m.group(1), len(fks))] = (m.group(1), [c.group(1) if c else re.sub(r'ies$', 'y', m.group(2)).rstrip('s') + '_id'], m.group(2), od.group(1) if od else '', ln(m.start()))
        continue
    if re.search(r'(?m)^class\s+\w+\(.*\bmodels\.Model\b', t):                                       # Django models (Rails above, SQL DDL below)
        for cm in re.finditer(r'(?ms)^class\s+(\w+)\([^)]*\):(.*?)(?=^class\s|\Z)', t):
            dbt = re.search(r'db_table\s*=\s*[\'"](\w+)', cm.group(2)); tb = (dbt.group(1) if dbt else cm.group(1)).lower()
            for f in re.finditer(r'(?m)^\s+(\w+)\s*=\s*models\.(\w+)\(([^)\n]*)', cm.group(2)):
                ty = f.group(2).lower(); a = f.group(3)
                col[(tb, f.group(1).lower())] = [ty, 'null=True' not in a.replace(' ', ''), None, ln(cm.start(2) + f.start())]
                if 'unique=True' in a.replace(' ', ''): uq.setdefault(tb, []).append([f.group(1).lower()])
                if ty in ('foreignkey', 'onetoonefield'): fks['%s#%d' % (tb, len(fks))] = (tb, [f.group(1).lower() + '_id'], 'model', ('db_constraint=False ' if 'db_constraint=False' in a.replace(' ', '') else '') + (re.search(r'on_delete\s*=\s*models\.(\w+)', a) or [None, ''])[1].lower(), ln(cm.start(2) + f.start()))
            for f in re.finditer(r'UniqueConstraint\([^)]*fields\s*=\s*[\[(]([^\])]*)', cm.group(2)): uq.setdefault(tb, []).append(names(f.group(1).replace("'", '').replace('"', '')))
        continue
    if not re.search(r'(?i)\b(create\s+table|alter\s+table|create\s+unique\s+index|drop\s+table)\b', t): continue
    dn = re.search(r'(?m)^\s*(?:public\s+|override\s+)*(?:async\s+)?(?:def\s+|function\s+)?(?:down|downgrade)\s*(?:[(:]|$)|\bexports\.down\b|^--\s*\+(?:goose|migrate)\s+Down', t); t = t[:dn.start()] if dn else t
    for m in re.finditer(r'(?is)create\s+(?:unlogged\s+)?table\s+(?:if\s+not\s+exists\s+)?' + I + r'\s*\(', t):
        for q in split(t[m.end():bal(t, m.end() - 1)]):
            s = q.strip(); at = ln(m.end() + t[m.end():].find(s))
            k = re.match(r'(?is)(?:constraint\s+\S+\s+)?(primary\s+key|unique(?:\s+nulls\s+not\s+distinct)?)\s*\(([^)]*)\)', s)
            if k: uq.setdefault(m.group(1).lower(), []).append(names(k.group(2))); continue
            k = re.match(r'(?is)(?:constraint\s+(\S+)\s+)?foreign\s+key\s*\(([^)]*)\)\s*references\s+' + I + RF + r'.*$', s)
            if k: fks[(k.group(1) or '').strip('"`').lower() or '%s_%s_fkey' % (m.group(1).lower(), '_'.join(names(k.group(2))))] = (m.group(1).lower(), names(k.group(2)), k.group(3).lower(), (k.group(5) or '').lower(), at); continue
            k = re.match(r'(?is)(?:constraint\s+\S+\s+)?check\s*\((.*)\)', s)
            if k: chk.setdefault(m.group(1).lower(), set()).update(x.lower() for x in re.findall(r'\b([a-z_]\w*)\b', k.group(1))); continue
            k = re.match(r'(?is)[\\"`\[]*(\w+)[\\"`\]]*\s+(.*)', s)
            if k and k.group(1).lower() not in ('key', 'index', 'unique', 'primary', 'constraint', 'like', 'exclude'): setcol(m.group(1), k.group(1), k.group(2), at)
    for m in re.finditer(r'(?is)alter\s+table\s+(?:only\s+)?(?:if\s+exists\s+)?' + I + r'\s+([^;`]*)', t):
        tb, body = m.group(1).lower(), m.group(2)
        for a in re.finditer(r'(?is)\badd\s+(?:column\s+)?(?:if\s+not\s+exists\s+)?(?!constraint\b|primary\b|unique\b|foreign\b|check\b|index\b)[\\"`]*(\w+)[\\"`]*\s+((?:[^,(]|\([^)]*\))*)', body): setcol(tb, a.group(1), a.group(2), ln(m.start()))
        for a in re.finditer(r'(?is)\balter\s+column\s+[\\"`]*(\w+)[\\"`]*\s+(?:set\s+data\s+)?type\s+([\w ]+(?:\([^)]*\))?)', body):
            if (tb, a.group(1).lower()) in col: col[(tb, a.group(1).lower())][0] = a.group(2).strip().lower()
        for a in re.finditer(r'(?is)\balter\s+column\s+[\\"`]*(\w+)[\\"`]*\s+(set|drop)\s+not\s+null', body):
            if (tb, a.group(1).lower()) in col: col[(tb, a.group(1).lower())][1] = a.group(2).lower() == 'set'
        for a in re.finditer(r'(?is)\bdrop\s+column\s+(?:if\s+exists\s+)?[\\"`]*(\w+)', body): col.pop((tb, a.group(1).lower()), None)
        for a in re.finditer(r'(?is)\badd\s+(?:constraint\s+(\S+)\s+)?foreign\s+key\s*\(([^)]*)\)\s*references\s+' + I + RF, body): fks[(a.group(1) or '').strip('"`').lower() or '%s_%s_fkey' % (tb, '_'.join(names(a.group(2))))] = (tb, names(a.group(2)), a.group(3).lower(), (a.group(5) or '').lower(), ln(m.start()))
        for a in re.finditer(r'(?is)\bdrop\s+constraint\s+(?:if\s+exists\s+)?' + I, body): fks.pop(a.group(1).lower(), None)
        for a in re.finditer(r'(?is)\badd\s+(?:constraint\s+\S+\s+)?(?:primary\s+key|unique(?:\s+nulls\s+not\s+distinct)?)\s*\(([^)]*)\)', body): uq.setdefault(tb, []).append(names(a.group(1)))
        for a in re.finditer(r'(?is)\badd\s+(?:constraint\s+\S+\s+)?check\s*\((.*?)\)\s*(?:not\s+valid)?\s*(?:,|$)', body): chk.setdefault(tb, set()).update(x.lower() for x in re.findall(r'\b([a-z_]\w*)\b', a.group(1)))
    for m in re.finditer(r'(?is)create\s+unique\s+index\s+(?:concurrently\s+)?(?:if\s+not\s+exists\s+)?(?:\S+\s+)?on\s+(?:only\s+)?' + I + r'\s*(?:using\s+\w+\s*)?\(', t):
        e = bal(t, m.end() - 1)                                                       # nested expressions: lower(btrim(email)) keys on email
        if re.search(r'(?i)where[^;]*deleted', re.split(r'[;`]', t[e + 1:e + 300])[0]): softuq.add(m.group(1).lower())
        uq.setdefault(m.group(1).lower(), []).append([x for q in split(t[m.end():e]) for x in ecols(q)])
    for m in re.finditer(r'(?is)\bdrop\s+table\s+(?:if\s+exists\s+)?' + I, t):
        tb = m.group(1).lower(); uq.pop(tb, None); chk.pop(tb, None); softuq.discard(tb)
        for k in [k for k in col if k[0] == tb]: col.pop(k)
        for k in [k for k, v in fks.items() if v[0] == tb]: fks.pop(k)
tables = {t for t, _ in col}
if '--columns' in sys.argv:                                       # one line per column, for schema-consistency-audit
    for (t, c), v in col.items(): print('alter table "%s" add column "%s" %s%s;' % (t, ORIG.get((t, c), c), v[0], ' not null' if v[1] else ''))
    sys.exit()
NAT = r'^(email|email_?address|username|login|handle|phone|phone_?number|mobile|slug|sku|idempotency_?key|external_?id)$'
SKIPT = r'(^|_)(logs?|events?|messages?|notifications?|audits?|history|histories|snapshots?|items|lines|attempts?|sessions?|tokens?|outbox|jobs?|webhooks?|deliveries|imports?|exports?)($|_)'
MONEY = r'^(\w*_)?(price|amount|total|balance|cost|fee|fees|salary|revenue|commission|discount|tax|subtotal|credit|debit|payout|wage|refund|charge)s?(_\w*)?$|^[a-z]+(Price|Amount|Total|Balance|Cost|Fee|Discount|Tax|Refund)s?$'
FKC = {(t, x) for t, c, *_ in fks.values() for x in c}                                    # every column of a composite FK
PKT = max(set(v[0] for (t, c), v in col.items() if c == 'id') or {''}, key=lambda y: sum(1 for (t, c), v in col.items() if c == 'id' and v[0] == y)).split('(')[0]
LOGT = r'(^|_)(logs?|events?|audits?|history|histories|snapshots?|messages?|notifications?|attempts?|outbox|webhooks?|deliveries)($|_)'   # rows that outlive the parent (§ 25)
STR = r'(text|varchar|character\s+varying|string|charfield)'                     # a string *_id beside non-string primary keys
EXT = r'^(external|provider|stripe|remote|payment_intent|customer_ext|vendor|gateway|psp)\w*_id$|^(request|session|trace|correlation|idempotency|message|span)_id$'
out = lambda tag, s: print('  %-4s %s' % (tag, s))
print('schema-integrity map — %d tables, %d columns, %d FKs, %d unique keys' % (len(tables), len(col), len(fks), sum(map(len, uq.values()))))
ten, logs, other = [], [], {}
NOREF = {'paid', 'unpaid', 'void', 'valid', 'invalid', 'bid', 'grid', 'uuid', 'guid', 'uid', 'rfid', 'android'}
def isref(c, ty):            # snake_case, camelCase (names arrive in lower case), created_by, and any other uuid column
    if c == 'id': return False
    return bool(re.search(r'_(id|by|uuid)$', c) or ty == 'uuid' or re.search(r'[a-z]{2}id$', c) and c not in NOREF and re.match(r'(uuid|int|bigint|integer|varchar|char|text)', ty))
for (t, c), (ty, nn, df, at) in sorted(col.items(), key=lambda x: (x[1][3].rpartition(':')[0], int('0' + x[1][3].rpartition(':')[2]))):
    if isref(c, ty) and (t, c) not in FKC and ty not in ('foreignkey', 'onetoonefield'):
        if c == 'tenant_id': ten.append(t)
        elif re.search(LOGT, t): logs.append(t)
        elif not re.search(r'_id$', c): other.setdefault(c, []).append('%s.%s %s no FK  %s' % (t, c, ty, at))
        else: out('§1', '%s.%s %s no FK%s  %s' % (t, c, ty, '  [external-looking]' if re.match(EXT, c) or re.match(STR, ty) and not re.match(STR, PKT) else '', at))
    if re.match(NAT, c) and not re.search(SKIPT, t) and not any(c in x for k in uq.get(t, []) for x in k):
        out('§3', '%s.%s no unique key covers it%s  %s' % (t, c, '' if (t, 'tenant_id') not in col else '  [tenant table]', at))
    elif re.match(NAT, c) and (t, 'tenant_id') in col and [c] in uq.get(t, []): out('§3', '%s.%s unique WITHOUT tenant_id on a tenant table  %s' % (t, c, at))
    if re.match(MONEY, c) and re.match(r'(float|double|real|money|floatfield)', ty): out('§4', '%s.%s %s  %s' % (t, c, ty, at))
    if re.match(r'(timestamp|datetime)\s*(\(\d\))?(\s+without\s+time\s+zone)?$', ty) or ty == 'datetime(rails)': out('§5', '%s.%s %s (no time zone)  %s' % (t, c, ty, at))
    if re.search(r'(^|_)(status|state|type|kind|role|stage|tier|plan|level)$', c) and re.match(r'(text|varchar|character varying|string|charfield)', ty) and c not in chk.get(t, set()):
        out('§6', '%s.%s %s, no CHECK/enum%s  %s' % (t, c, ty, '' if nn else ', nullable', at))
    if c == 'id' and re.match(r'(serial|integer|int|int4|smallint|mediumint|autofield)$', ty) and (df or '').lower() != 'autoincrement': out('§7', '%s.id %s  %s' % (t, ty, at))
    if re.search(r'(invoice|receipt|credit_?note|bill|voucher|fiscal)\w*_?(number|no|num|seq)$', c) and re.search(r'(?i)nextval|serial|identity|auto_increment|autoincrement', '%s %s' % (ty, df)): out('§11', '%s.%s from a sequence (%s)  %s' % (t, c, df or ty, at))
for c, rows in other.items():            # more than three tables with one name: one decision, one line
    if len(rows) > 3: out('§1', '%s has no FK on %d tables: one decision; first: %s' % (c, len(rows), rows[0]))
    else: [out('§1', r) for r in rows]
if ten: out('§1', 'tenant_id has no FK on %d tables: one decision (the tenancy policy), not %d rows' % (len(set(ten)), len(ten)))
if logs: out('§1', '%d *_id columns without an FK in %d log/event/history tables (precedents/data.md § 21, § 25): read the table list only if no policy names them' % (len(logs), len(set(logs))))
for t, c, par, od, at in fks.values():
    if not od or 'db_constraint' in od: out('§2', '%s.%s -> %s  ON DELETE %s  %s' % (t, ','.join(c), par, od or 'not stated (the engine or ORM default applies)', at))
    elif 'cascade' in od and re.search(r'^(users?|tenants?|accounts?|organi[sz]ations?|merchants?|customers?|companies|workspaces?)$', par) and re.search(r'invoice|payment|ledger|transaction|journal|audit|receipt|payout|refund|order', t): out('§2', '%s.%s -> %s  ON DELETE CASCADE into a record of fact  %s' % (t, ','.join(c), par, at))
soft = sorted({t for t, c in col if re.match(r'(deleted_?at|is_?deleted|deleted|archived_?at)$', c)})
print('§9 soft-delete tables: %s' % (', '.join(soft) or 'none'))
for t in soft:
    if t not in softuq and any(re.match(NAT, x) for k in uq.get(t, []) for x in k): out('§3', '%s: unique key on a natural column ignores soft delete (no WHERE deleted_at IS NULL)' % t)
for t, w, at in raws:
    if t in soft and not re.search(r'(?i)deleted|archived', w): out('§9', '%s read with no deleted predicate in the statement  %s' % (t, at))
PII = r'^(?!\w*_(?:id|prefix|type)$|(?:require|is|has|show|allow)_)(\w+_)?(e?mail\w*|phone\w*|mobile\w*|(first|last|full|middle|display)_?name|address\w*|street\w*|postal_?code|zip\w*|dob|date_of_birth|birth_?date|national_?id\w*|ssn|passport\w*|tax_?id|iban|card_\w+|ip_?address|ip|lat|lng|latitude|longitude|device_?id)$'
pii = {}
for t, c in col:
    if re.match(PII, c) and not re.search(SKIPT, t): pii.setdefault(t, []).append(c)
print('§10 PII columns in %d tables:' % len(pii))
for t in sorted(pii, key=lambda x: -len(pii[x]))[:25]: out('§10', '%s(%s)' % (t, ', '.join(sorted(pii[t]))))
if len(pii) > 25: print('  …  %d more tables' % (len(pii) - 25))
