import json, re, sys
LIT = re.compile(r'\[(?:\d+[smhdw]|\$__interval)\]'); CTR = re.compile(r'(?<![\w:])([A-Za-z_:][\w:]*_total)\b')
def walk(ps):
    for p in ps or []:
        if isinstance(p, dict): yield p; yield from walk(p.get('panels'))
for f in sys.argv[1:]:
    try: d = json.load(open(f))
    except Exception as e: print(f'{f}: not JSON ({e})'); continue
    d = d.get('dashboard', d) if isinstance(d, dict) else {}
    dsv = [v for v in (d.get('templating') or {}).get('list', []) if v.get('type') == 'datasource']
    print(f"{f}: {d.get('title')!r} ds-variable={'yes' if dsv else 'no'}")
    for p in walk(d.get('panels')):
        if p.get('type') in ('row', 'text', 'news', 'dashlist'): continue
        ds = p.get('datasource'); uid = ds.get('uid') if isinstance(ds, dict) else ds
        unit = ((p.get('fieldConfig') or {}).get('defaults') or {}).get('unit'); fl = set()
        if uid and not str(uid).startswith('$') and uid not in ('-- Grafana --', '-- Mixed --', '-- Dashboard --'): fl.add(f'ds-uid={uid}')
        if not unit: fl.add('no-unit')
        for t in p.get('targets') or []:
            e = t.get('expr') or ''
            fl.update('window=' + m.group(0) for m in LIT.finditer(e))
            fl.update('counter-no-rate=' + m.group(1) for m in CTR.finditer(e) if not re.search(r'\b(?:rate|irate|increase|resets|changes)\($', e[:m.start()].rstrip()))
        if fl: print(f"  {p.get('title')!r}: {' '.join(sorted(fl))}")
