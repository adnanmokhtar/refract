import sys, collections
down, up = collections.defaultdict(set), collections.defaultdict(set)
for line in open(sys.argv[1], encoding='utf-8').read().splitlines()[1:]:
    c, p, k, w = (line.split('\t') + ['', '', '', ''])[:4]
    down[p].add(c); up[c].add(p)
def walk(g, n):
    seen, st = set(), [n]
    while st:
        for x in g[st.pop()] - seen:
            seen.add(x); st.append(x)
    return sorted(seen)
print('downstream of', sys.argv[2], ':', ' '.join(walk(down, sys.argv[2])) or 'none in the graph')
print('upstream of', sys.argv[2], ':', ' '.join(walk(up, sys.argv[2])) or 'none')
