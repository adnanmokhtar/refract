#!/usr/bin/env python3
# payload-drift.py <processor list> <producer list>: job-lifecycle-scan §3, a field the worker reads that a sender does not set
import re, sys
def L(p): return [f for f in open(p, 'rb').read().decode('utf-8', 'replace').split('\0') if f]
def R(f):
    try: return open(f, encoding='utf-8', errors='replace').read()
    except OSError: return ''
def N(s, i): return s.count('\n', 0, i) + 1
def A(s, i):   # top-level arguments of the call whose '(' ends at i
    d, q, out, cur, j = 0, None, [], i, i
    while j < len(s):
        c = s[j]
        if q:
            if c == '\\': j += 1
            elif c == q: q = None
        elif c in '"\'`': q = c
        elif c in '([{': d += 1
        elif c in ')]}':
            if d == 0: return out + [s[cur:j]]
            d -= 1
        elif c == ',' and d == 0: out.append(s[cur:j]); cur = j + 1
        j += 1
    return out
proc, prod = L(sys.argv[1]), L(sys.argv[2]); JS = ('.ts', '.mts', '.cts', '.js', '.mjs', '.cjs')
reads, sets, opened = {}, {}, set()
for f in proc:
    s = R(f) if f.endswith(JS) else ''
    qs = {a or b for a, b in re.findall(r'@Processor\(\s*["\'`]([^"\'`]+)|\bnew\s+Worker\s*(?:<[^>]*>)?\(\s*["\'`]([^"\'`]+)', s)}
    if len(qs) != 1: continue
    q = qs.pop()
    for m in re.finditer(r'\bjob\.data\??\.(\w+)(?!\s*(?:\?\?|\|\|))', s): reads.setdefault(q, []).append((f, N(s, m.start()), m.group(1)))
    for m in re.finditer(r'\{([^{}]*)\}\s*=\s*job\.data\b', s):
        for k in m.group(1).split(','):
            k = re.match(r'\s*(\w+)\s*(:[^=]*)?$', k)
            if k: reads.setdefault(q, []).append((f, N(s, m.start()), k.group(1)))
for f in prod:
    s = R(f) if f.endswith(JS) else ''
    v = {m.group(2): m.group(1) for m in re.finditer(r'@InjectQueue\(\s*["\'`]([^"\'`]+)["\'`]\s*\)\s*(?:(?:private|public|protected|readonly)\s+)*(\w+)', s)}
    v.update({m.group(1): m.group(2) for m in re.finditer(r'\b(?:const|let|var)\s+(\w+)\s*=\s*new\s+Queue\s*(?:<[^>]*>)?\(\s*["\'`]([^"\'`]+)', s)})
    for m in re.finditer(r'\b(\w+)\s*\.\s*(add|addBulk)\s*\(', s):
        q = v.get(m.group(1))
        if not q: continue
        a = A(s, m.end()); p = a[1].strip() if len(a) > 1 else ''
        items = A(p[1:-1] + ')', 0) if m.group(2) == 'add' and p.startswith('{') and p.endswith('}') else None
        keys = [re.match(r'\s*["\']?(\w+)["\']?\s*(?::|$)', x) for x in items or [] if x.strip()]
        if items is None or not all(keys): opened.add(q); continue
        sets.setdefault(q, []).append((f, N(s, m.start()), {k.group(1) for k in keys}))
cmp_ = skip = 0
for q in sorted(reads):
    if q in opened or q not in sets: skip += 1; continue
    cmp_ += 1; have = set().union(*[k for _, _, k in sets[q]])
    for f, n, k in reads[q]:
        if k not in have: print(f"3w {f}:{n} job.data.{k} — no producer of '{q}' sets it (" + "; ".join(f"{pf}:{pn} sets {', '.join(sorted(pk))}" for pf, pn, pk in sets[q]) + ")")
tasks = {}
for f in proc:
    s = R(f) if f.endswith('.py') else ''
    for m in re.finditer(r'^[ \t]*@(?:shared_task|\w+\.task)\b(\((?:[^()]|\([^()]*\))*\))?[^\n]*\n(?:[ \t]*@[^\n]*\n)*[ \t]*(?:async\s+)?def\s+(\w+)\s*\(', s, re.M):
        req, ps = [], A(s, m.end())
        for i, p in enumerate(x.strip() for x in ps):
            if p.startswith('*'): break
            if not p or p == '/' or (i == 0 and re.search(r'\bbind\s*=\s*True', m.group(1) or '')) or re.search(r'(?<![=<>!])=(?!=)', p): continue
            req.append(re.match(r'\w+', p).group(0))
        tasks[m.group(2)] = (f, N(s, m.start(2)), req)
calls = 0
for f in prod:
    s = R(f) if f.endswith('.py') else ''
    for m in re.finditer(r'\b(\w+)\.(delay|apply_async)\s*\(|\bsend_task\s*\(\s*["\'](?:[\w.]*\.)?(\w+)["\']\s*,?', s):
        name = m.group(1) or m.group(3); t = tasks.get(name)
        if not t: continue
        a = [x.strip() for x in A(s, m.end()) if x.strip()]; kw = {x.split('=', 1)[0].strip(): x.split('=', 1)[1].strip() for x in a if re.match(r'\w+\s*=(?!=)', x)}
        if m.group(2) == 'delay': pos, ks = [x for x in a if not re.match(r'\w+\s*=(?!=)', x)], set(kw)
        else:
            lit = kw.get('args', a[0] if a and not re.match(r'\w+\s*=(?!=)', a[0]) else '()')
            if not re.match(r'^[\[(].*[\])]$', lit, re.S): continue
            pos = [x for x in A(lit[1:-1] + ')', 0) if x.strip()]
            ks = set(re.findall(r'["\'](\w+)["\']\s*:', kw.get('kwargs', '')))
        if any(x.startswith('*') for x in pos): continue
        calls += 1; miss = [r for r in t[2][len(pos):] if r not in ks]
        if miss: print(f"3w {t[0]}:{t[1]} {name}() requires {len(t[2])} ({', '.join(t[2])}) — {f}:{N(s, m.start())} passes {len(pos)}: missing {', '.join(miss)}")
print(f"3w whole-repo lane: {cmp_} queues compared (job.data reads vs literal producer payloads), {skip} skipped (no literal producer in ROOTS, or a spread / non-literal / addBulk payload: read) · {len(tasks)} tasks, {calls} callers checked")
