import csv, re, sys, collections
tot = collections.Counter(); runs = collections.Counter()
for f in sys.argv[1:]:
    for r in csv.DictReader(open(f, encoding='utf-8', newline='')):
        b = next((r[k] for k in r if k and k.lower() in ('total_bytes_billed', 'total_bytes_processed', 'bytes_scanned')), '0') or '0'
        q = next((r[k] for k in r if k and k.lower() in ('query', 'query_text')), '') or ''
        m = re.search(r'"node_id"\s*:\s*"([^"]+)"', q)
        key = m.group(1) if m else (r.get('query_hash') or q[:60])
        tot[key] += int(float(b)); runs[key] += 1
for k, v in tot.most_common(10):
    print('history %-40s %8.2f GiB over %d runs (measured: recorded file)' % (k, v / 2**30, runs[k]))
