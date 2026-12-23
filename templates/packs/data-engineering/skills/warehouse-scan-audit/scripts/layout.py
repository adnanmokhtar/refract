import json, sys
g = json.load(open(sys.argv[1], encoding='utf-8')); nodes = g['nodes']
cfg = lambda n, k: ((nodes.get(n) or {}).get('config', {}).get(k) or {}).get('value')
par = {}
for c, p, kind, w in g['edges']:
    par.setdefault(c, []).append(p)
for n in sorted(nodes):
    pb, cb, rpf = cfg(n, 'partition_by'), cfg(n, 'cluster_by'), cfg(n, 'require_partition_filter')
    if pb or cb:
        print('layout %s  partition_by=%s cluster_by=%s require_partition_filter=%s  (%s)' % (n, json.dumps(pb), json.dumps(cb), rpf, nodes[n].get('path')))
def depth(n, seen=()):
    if n in seen or str(cfg(n, 'materialized') or 'view').lower() != 'view' or not n.startswith('model.'):
        return 0
    return 1 + max([depth(p, seen + (n,)) for p in par.get(n, [])] or [0])
for n in sorted(nodes):
    d = depth(n)
    if d >= 3:
        print('view-chain %s depth=%d (%s)' % (n, d, nodes[n].get('path')))
