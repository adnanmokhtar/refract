# Profiles the schema map per convention: case, time zone, type and nullable drift, audit fields, object names.
import os, re, subprocess, sys
from collections import Counter, defaultdict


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
sql, root = open(sys.argv[1], encoding='utf-8').read(), sys.argv[2]
cols = defaultdict(dict)                                   # cols[table][column] = (type, nullable)
for m in re.finditer(r'(?im)^alter table "(\w+)" add column "(\w+)" ([^;\n]+?)(?: default [^;\n]*)?;', sql):
    t = m.group(3).lower(); cols[m.group(1)][m.group(2)] = (re.sub(r'\s*not null$', '', t), not t.endswith('not null'))
case = Counter('camel' if re.search(r'[a-z][A-Z]', c) else 'Pascal' if c[:1].isupper() else 'snake' for T in cols.values() for c in T)
print('column case styles: %s' % dict(case))
if not cols: print('NOT-RUN (no schema this script can read): profile it by reading the migrations'); sys.exit()
ts = [(t, c, ty) for t, T in cols.items() for c, (ty, n) in T.items() if ty.startswith('timestamp') or ty.startswith('datetime')]
naive = [x for x in ts if not re.match(r'timestamptz|datetimefield|timestamp\S* with time zone', x[2])]
print('timezone: %d timestamp columns, %d without a zone%s' % (len(ts), len(naive), ': ' + ', '.join('%s.%s' % x[:2] for x in naive[:10]) if naive else ''))
by = defaultdict(list)
for t, T in cols.items():
    for c, (ty, n) in T.items(): by[c].append((t, re.sub(r'\(.*', '', ty), n))
drift = sorted(((c, Counter(x[1] for x in v)) for c, v in by.items() if len(v) >= 3 and len({x[1] for x in v}) > 1), key=lambda x: -sum(x[1].values()))
print('type drift (same name, several base types; %d names): %s' % (len(drift), '; '.join('%s %s' % (c, dict(k)) for c, k in drift[:12])))
nul = sorted(((c, sum(x[2] for x in v), len(v)) for c, v in by.items() if len(v) >= 3 and 0 < sum(x[2] for x in v) < len(v) and c not in ('id',)), key=lambda x: -x[2])
print('nullable drift (same name; %d names): %s' % (len(nul), '; '.join('%s %d/%d nullable' % x for x in nul[:12])))
stamp = Counter(c for T in cols.values() for c in T if re.match(r'(created|updated|modified|inserted|deleted)(_?at|_?on|_time|_date)?$|^(creation|modification)_\w+$|^last_modified$', c))
print('timestamp names: %s' % dict(stamp))
miss = [t for t, T in cols.items() if not {'created_at', 'updated_at'} <= set(T) and not {'createdAt', 'updatedAt'} <= set(T)]
print('audit fields: %d of %d tables lack created_at + updated_at%s' % (len(miss), len(cols), ': ' + ', '.join(sorted(miss)[:12]) if miss else ''))
print('collation: %d explicit COLLATE clauses (Postgres has no per-table charset: charset-drift is N/A there)' % len(re.findall(r'(?i)\bcollate\b', sql)))
pat = lambda n: next((p for p, r in (('idx_*', r'^idx_'), ('ix_*', r'^ix_'), ('*_idx', r'_idx$'), ('*_index', r'_index$'), ('*_unique', r'_unique$'), ('*_uniq', r'_uniq$'),
        ('*_key', r'_key$'), ('*_pkey', r'_pkey$'), ('*_fkey', r'_fkey$'), ('*_foreign', r'_foreign$'), ('*_fk', r'_fk$'), ('*_check', r'_check$')) if re.search(r, n)), 'other')
first, last, count = {}, {}, Counter()
for dp, dns, fns in git_walk(root):
    dns[:] = [d for d in dns if d not in ('node_modules', '.git', 'dist', 'build', 'vendor', '.venv')]
    if not re.search(r'(^|/)(migrations?|migrate|alembic|versions)(/|$)', os.path.relpath(dp, root).replace(os.sep, "/")): continue
    for f in sorted(fns):
        d = re.search(r'(\d{8})', f)
        if not d or not re.search(r'\.(sql|ts|js|py|rb|php)$', f): continue
        t = open(os.path.join(dp, f), encoding='utf-8', errors='replace').read()
        for m in re.finditer(r'(?i)(?:create\s+(?:unique\s+)?index\s+(?:concurrently\s+)?(?:if\s+not\s+exists\s+)?|add\s+constraint\s+)["`]?(\w+)', t):
            p = pat(m.group(1)); count[p] += 1; first[p] = min(first.get(p, d.group(1)), d.group(1)); last[p] = max(last.get(p, d.group(1)), d.group(1))
print('object-name patterns by migration date (pattern count first..last): %s' % '; '.join('%s %d %s..%s' % (p, n, first[p], last[p]) for p, n in count.most_common()))
