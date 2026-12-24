# Cuts each `rg -n -A40 --null` window at the closing brace of the block its opener line opens.
# Cut each `rg -n -A40 --null` window at the closing brace of a block the opener line opens (`tx.run(async () => {`);
# a BEGIN / BeginTx / decorator opener keeps its 40 lines. Each line is tagged with the opener's line number.
import re, sys
op = None
for raw in sys.stdin.buffer:
    s = raw.decode('utf-8', 'replace').rstrip('\n')
    if s == '--': op = None; continue
    f, _, rest = s.partition('\0'); m = re.match(r'(\d+)([:-])(.*)', rest)
    if not m: continue
    n, k, t = m.groups()
    if k == ':': op = [f, n, 0, t.count('{') > t.count('}')]   # cut only when the opener line opens the block (a callback)
    if not op or op[0] != f: continue
    op[2] += t.count('{') - t.count('}')
    print('%s%s%s%s%s  [tx opened :%s]' % (f, k, n, k, t, op[1]))
    if op[3] and op[2] <= 0: op = None
