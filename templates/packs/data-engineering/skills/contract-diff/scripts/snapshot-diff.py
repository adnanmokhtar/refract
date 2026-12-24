import csv, re, statistics, sys, collections
groups = collections.defaultdict(list)          # <table>_<YYYY-MM[-DD]>.csv → one group per table, ordered by date
pair = sys.argv[1] == '--pair'                  # two files the caller named (SNAP_A, SNAP_B): compared whatever their names
for p in sys.argv[2 if pair else 1:]:
    m = re.match(r'(.*/)?([A-Za-z]\w*?)_(\d{4}-\d{2}(?:-\d{2})?)\.csv$', p)
    if m:
        groups[m.group(2)].append((m.group(3), p))
pairs = [(t, sorted(v)[-2], sorted(v)[-1]) for t, v in groups.items() if len(v) >= 2]
if pair:
    pa, pb = sys.argv[2:4]
    pairs = [(re.sub(r'.*/|\.\w+$', '', pb), ('', pa), ('', pb))]
if not pairs:
    sys.exit(1)
def load(p):
    return list(csv.DictReader(open(p, encoding='utf-8', newline='')))
for t, (da, pa), (db, pb) in pairs:
    a, b = load(pa), load(pb)
    for col in (a[0].keys() if a else []):
        va, vb = [r.get(col) for r in a], [r.get(col) for r in b]
        na = sum(1 for v in va if v in ('', None)) / max(len(va), 1); nb = sum(1 for v in vb if v in ('', None)) / max(len(vb), 1)
        if abs(nb - na) >= 0.05:
            print('%s.%s null rate %.0f%% -> %.0f%% (%s vs %s)' % (t, col, na * 100, nb * 100, pa, pb))
        try:
            fa = [float(v) for v in va if v not in ('', None)]; fb = [float(v) for v in vb if v not in ('', None)]
            ma, mb = statistics.median(fa), statistics.median(fb)
            if ma and mb and (mb / ma >= 8 or ma / mb >= 8):
                print('%s.%s median %g -> %g (x%.0f; row counts %d/%d): unit or magnitude shift? (%s vs %s)' % (t, col, ma, mb, max(mb / ma, ma / mb), len(a), len(b), pa, pb))
        except (ValueError, statistics.StatisticsError):
            new = sorted(set(vb) - set(va))
            if new and len(set(va)) <= 20 and not re.search(r'(^|_)id$', col):
                print('%s.%s new members %s (%s vs %s): read every CASE on this column' % (t, col, new, pa, pb))
