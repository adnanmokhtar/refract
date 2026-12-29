# Reads every schema source under the root and prints foreign keys and predicates with no serving index.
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
I = r'[\\"`\[]*(?:\w+[\\"`\]]*\.[\\"`\[]*)?(\w+)[\\"`\]]*'                      # [schema.]name, quotes stripped
def split(s):
    out, d, cur = [], 0, ''
    for ch in s:
        d += (ch == '(') - (ch == ')')
        if ch == ',' and d == 0: out.append(cur); cur = ''
        else: cur += ch
    return out + [cur]
def bal(s, i):                                                                    # the ')' closing s[i], at any depth
    d = 0
    for j in range(i, len(s)):
        d += (s[j] == '(') - (s[j] == ')')
        if not d: return j
    return len(s) - 1
def cols(s): return [('(' + ' '.join(q.split()) + ')') if '(' in q else re.match(r'[\\"`\[]*(\w*)', q).group(1).lower() for q in (x.strip() for x in split(s)) if q]
fks, idx, preds = {}, {}, []                                                      # fks[name] = (table, cols, parent, at)
def add(n, t, c, k, w=''): idx[(n or '').strip('"`[]\\').lower() or '%s(%s)#%d' % (t, ','.join(c), len(idx))] = (t.lower(), c, k, w)
def fk(n, t, c, par, at): fks[(n or '').strip('"`[]\\').lower() or '%s_%s_fkey' % (t.lower(), '_'.join(c))] = (t.lower(), c, par.lower(), at)
files = sorted(os.path.join(dp, f) for dp, dns, fns in git_walk(R) for f in fns if not dns.__setitem__(slice(None), [d for d in dns if d not in SKIP])
               and re.search(r'\.(sql|prisma|ts|js|mjs|py|rb|php|java|kt|go|cs|exs)$', f) and not re.search(r'\.(spec|test|e2e-spec|mock|stories)\.', f)) + sys.argv[2:] + [SQ][:bool(SQ)]
for p in files:
    t = open(p, encoding='utf-8', errors='replace').read().replace('\\"', '"'); rel = p if p in sys.argv[2:] + [SQ] else os.path.relpath(p, R).replace(os.sep, "/")
    def ln(pos):                                                                  # H0's `-- @src file:line` markers name the origin
        k = t.rfind('-- @src ', 0, pos) if p == SQ else -1
        if k < 0: return '%s:%d' % (rel, t.count('\n', 0, pos) + 1)
        e = t.find('\n', k); f, _, l = t[k + 8:e].rpartition(':'); return '%s:%d' % (f, int(l) + t.count('\n', e + 1, pos))
    if p != SQ and not re.search(r'(?i)migrat|(^|/)(scripts?|seeds?|seeders?|ai|docs?)/', rel):              # raw-SQL access paths (§2/§3)
        for m in re.finditer(r'(?is)\bfrom\s+' + I + r'(?:\s+(?:as\s+)?(?!where\b)["`]?\w+["`]?)?\s+where\s+(.{1,300}?)(?:\border\s+by\s+(?:["`]?\w+["`]?\.)?["`]?(\w+)\b(?!\s*\()|\b(?:limit|offset|returning|group\s+by)\b|;|["\'`]\s*[+),;]|$)', t):
            pc = [c.lower() for c in re.findall(r'(?i)(?:["`]?\w+["`]?\.)?["`]?([a-z_]\w*)["`]?\s*(?:=|<|>|!=|\bin\b|\bis\b|\bi?like\b|\bbetween\b)', m.group(2))]
            ob = '' if re.search(r'(?i)\bunion\b', t[max(0, m.start() - 600):m.start()]) else (m.group(3) or '').lower()   # a later UNION branch: the ORDER BY is the outer one
            if (pc or '${' in m.group(2)) and not re.match(r'\s*(\*|//|#|--)', t[t.rfind('\n', 0, m.start()) + 1:m.start()]): preds.append((m.group(1).lower(), pc, ob, ln(m.start()), '${' in m.group(2)))
    if any(rel == c or c.endswith('/') and rel.startswith(c) for c in COV): continue        # H0's map already holds this file's DDL
    if p.endswith('.prisma'):
        for mm in re.finditer(r'(?ms)^model\s+(\w+)\s*\{(.*?)^\}', t):
            b = mm.group(2); tb = (re.search(r'@@map\("(\w+)"\)', b) or mm).group(1)
            for f in re.finditer(r'(?m)^\s*(\w+)\s+\w+[?\[\]]*\s+[^\n]*?@(id|unique)\b', b): add(None, tb, [f.group(1).lower()], 'unique')
            for f in re.finditer(r'(?m)^\s*\w+\s+(\w+)\??\s+@relation\([^)]*fields:\s*\[([^\]]*)\]', b): fk(None, tb, cols(f.group(2)), f.group(1), ln(mm.start(2) + f.start()))
            for f in re.finditer(r'@@(index|unique|id)\(\s*(?:fields:\s*)?\[([^\]]*)\]', b): add(None, tb, cols(f.group(2)), 'index' if f.group(1) == 'index' else 'unique')
        continue
    if not re.search(r'(?i)\b(create\s+(unique\s+)?index|foreign\s+key|references|create\s+table|primary\s+key|add_index|t\.index|drop\s+(table|index|constraint))\b', t): continue
    dn = re.search(r'(?m)^\s*(?:public\s+|override\s+)*(?:async\s+)?(?:def\s+|function\s+)?(?:down|downgrade)\s*(?:[(:]|$)|\bexports\.down\b|^--\s*\+(?:goose|migrate)\s+Down', t); t = t[:dn.start()] if dn else t   # skip down()/downgrade
    for m in re.finditer(r'(?is)create\s+(?:unlogged\s+)?table\s+(?:if\s+not\s+exists\s+)?' + I + r'\s*\(', t):     # CREATE TABLE body
        for q in (x.strip() for x in split(t[m.end():bal(t, m.end() - 1)])):
            k = re.match(r'(?is)(?:constraint\s+\S+\s+)?(primary\s+key|unique|(?:unique\s+)?(?:key|index)\s+\S+)\s*\(([^)]*)\)', q)
            if k: add(None, m.group(1), cols(k.group(2)), 'index' if re.match(r'(?i)(key|index)', k.group(1)) else 'unique'); continue
            k = re.match(r'(?is)(?:constraint\s+(\S+)\s+)?foreign\s+key\s*\(([^)]*)\)\s*references\s+' + I, q)
            if k: fk(k.group(1), m.group(1), cols(k.group(2)), k.group(3), ln(m.end() + t[m.end():].find(q))); continue
            k = re.match(r'(?is)[\\"`\[]*(\w+)[\\"`\]]*\s+\w[^,]*?\breferences\s+' + I, q)
            if k: fk(None, m.group(1), [k.group(1).lower()], k.group(2), ln(m.end() + t[m.end():].find(q))); continue
            k = re.match(r'(?is)[\\"`\[]*(\w+)[\\"`\]]*\s+\w[^,]*?\b(primary\s+key|unique)\b', q)
            if k and k.group(1).lower() not in ('constraint', 'check'): add(None, m.group(1), [k.group(1).lower()], 'unique')
    A = r'(?is)alter\s+table\s+(?:only\s+)?(?:if\s+exists\s+)?' + I
    for m in re.finditer(A + r'\s+add\s+(?:constraint\s+(\S+)\s+)?foreign\s+key\s*\(([^)]*)\)\s*references\s+' + I, t): fk(m.group(2), m.group(1), cols(m.group(3)), m.group(4), ln(m.start()))
    for m in re.finditer(A + r'\s+add\s+(?:column\s+)?(?:if\s+not\s+exists\s+)?[\\"`]*(\w+)[\\"`]*\s+\w[\w ()]*?\breferences\s+' + I, t): fk(None, m.group(1), [m.group(2).lower()], m.group(3), ln(m.start()))
    for m in re.finditer(A + r'\s+add\s+(?:constraint\s+(\S+)\s+)?(?:primary\s+key|unique)\s*\(([^)]*)\)', t): add(m.group(2), m.group(1), cols(m.group(3)), 'unique')
    for m in re.finditer(r'(?is)create\s+(unique\s+)?index\s+(?:concurrently\s+)?(?:if\s+not\s+exists\s+)?(?:' + I + r'\s+)?on\s+(?:only\s+)?' + I + r'\s*(?:using\s+(\w+)\s*)?\(', t):
        e = bal(t, m.end() - 1); tail = re.split(r'[;`]', t[e + 1:e + 300])[0]; wh = re.search(r'(?is)\bwhere\b\s*(.*)', tail)
        add(m.group(2), m.group(3), cols(t[m.end():e]), ('unique' if m.group(1) else 'index') + ('/' + m.group(4).lower() if m.group(4) and m.group(4).lower() != 'btree' else '') + ('/partial' if wh else '') + ('/include' if re.match(r'(?is)\s*include\s*\(', tail) else ''), ' '.join(wh.group(1).split()) if wh else '')
    for m in re.finditer(r'(?s)create_table "(\w+)".*?\n  end\b', t):                                  # Rails db/schema.rb (Prisma and SQL DDL above)
        add(None, m.group(1), ['id'], 'unique')
        for f in re.finditer(r't\.index \[([^\]]*)\](.*)', m.group(0)): add(f.group(2) and (re.search(r'name: "(\w+)"', f.group(2)) or [None, None])[1], m.group(1), re.findall(r'"(\w+)"', f.group(1)), 'unique' if 'unique: true' in f.group(2) else 'index')
    for m in re.finditer(r'add_foreign_key "(\w+)", "(\w+)"(?:, column: "(\w+)")?', t): fk(None, m.group(1), [m.group(3) or re.sub(r'ies$', 'y', m.group(2)).rstrip('s') + '_id'], m.group(2), ln(m.start()))
    for m in re.finditer(r'(?is)\bdrop\s+(?:constraint|index)\s+(?:concurrently\s+)?(?:if\s+exists\s+)?' + I, t): idx.pop(m.group(1).lower(), None); fks.pop(m.group(1).lower(), None)
    for m in re.finditer(r'(?is)\bdrop\s+table\s+(?:if\s+exists\s+)?' + I, t):
        for d in (idx, fks): [d.pop(n) for n in [n for n, v in d.items() if v[0] == m.group(1).lower()]]
lead = {}
for n, (tb, c, k, w) in idx.items(): lead.setdefault(tb, []).append((n, c, k, w))
HOT = r'^(updated_at|last_\w+|\w+_count|\w+_seen_at|heartbeat\w*|accessed_at|locked_\w+|attempts?)$'
TEN = r'^(tenant|org|organi[sz]ation|account|workspace|company|team)_id$'
print('§1 FK with no index/key leading with its columns, compared as a set (Postgres/SQLite; InnoDB creates one):'); led = 0
for n, (tb, c, par, at) in sorted(fks.items(), key=lambda x: x[1][3]):
    L = [(ic, k) for _, ic, k, w in lead.get(tb, []) if 'partial' not in k or all(re.fullmatch(r'(\w+) is not null', x) and x.split()[0] in c for x in ' '.join(re.sub(r'[()"]', ' ', w.lower()).split()).split(' and '))]   # `WHERE fk IS NOT NULL` serves the check
    if any(set(ic[:len(c)]) == set(c) for ic, k in L): continue
    if len(c) > 1 and any(ic[0] in c and not re.match(TEN, ic[0]) for ic, k in L): led += 1; continue        # (tenant_id, x) served by an index led by x
    sec = [n2 for n2, ic, k, w in lead.get(tb, []) if ic[1:1 + len(c)] == c]
    print('  %s.%s -> %s  %s%s' % (tb, ','.join(c), par, at, '  [2nd column of %s]' % sec[0] if sec else ''))
if led: print('  (%d composite FKs served by an index led by their non-tenant column: not listed)' % led)
print('§2/§3 raw-SQL filter (| sort) with no index leading with a filter column, or the sort not inside one:'); blind = []
for tb, pc, ob, at, var in preds:
    hit = [(n, c) for n, c, k, w in lead.get(tb, []) if c[0] in pc and 'partial' not in k]
    part = [('%s(%s)' % (n, ','.join(c)), w) for n, c, k, w in lead.get(tb, []) if 'partial' in k and (c[0] in pc or any(re.search(r'\b%s\b' % x, w) for x in pc))]
    if tb in lead and not hit and not pc: blind.append(at)
    elif tb in lead and not hit and var: print('  UNKNOWN  %s: %s + ${…} | %s  %s (the WHERE is partly interpolated: read its builder)' % (tb, ','.join(pc), ob or '-', at))
    elif tb in lead and not hit and part: print('  PARTIAL-CANDIDATE %s: %s | %s  %s (%s where %s: serves it only if the query implies that predicate)' % (tb, ','.join(pc), ob or '-', at, part[0][0], part[0][1][:80]))
    elif tb in lead and not hit: print('  NO-INDEX %s: %s | %s  %s' % (tb, ','.join(pc), ob or '-', at))
    elif hit and ob and ob not in pc and not any(ob in c for _, c in hit): print('  SORT     %s: %s | %s  %s (best %s)' % (tb, ','.join(pc), ob, at, hit[0][0]))
if blind: print('  UNKNOWN  %d statement(s) whose whole WHERE is interpolated (`${where}`): read each builder — %s' % (len(blind), ' '.join(blind[:4]) + (' …' if len(blind) > 4 else '')))
print('§3 composite led by a time/range-looking column · §4 left-prefix duplicate · §7 hot-update column indexed:')
for tb, L in sorted(lead.items()):
    for n, c, k, w in L:
        if len(c) > 1 and re.search(r'(_at|_on|date|time|ts)$', c[0]): print('  §3 %s: %s(%s)' % (tb, n, ','.join(c)))
        for n2, c2, k2, w2 in L:
            if n != n2 and k == 'index' and '/' not in k2 and c2[:len(c)] == c and (len(c2) > len(c) or n < n2): print('  §4 %s: %s(%s) inside %s(%s) [%s]' % (tb, n, ','.join(c), n2, ','.join(c2), k2))
        if any(re.match(HOT, x) for x in c): print('  §7 %s: %s(%s)  [%d indexes on table]' % (tb, n, ','.join(c), len(L)))
print('parsed: %d FKs, %d live indexes/keys in %d tables%s' % (len(fks), len(idx), len(lead), ' (H0 map: %s)' % SQ if SQ else ''))
