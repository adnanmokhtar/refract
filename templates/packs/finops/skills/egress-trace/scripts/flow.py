import ipaddress, sys, collections
# usage: flow.py <inventory.tsv: cidr<TAB>label<TAB>zone> <flow-log files (AWS default v2 format)...>
inv = []
for line in open(sys.argv[1]):
    if line.strip() and not line.startswith('#'):
        cidr, label, zone = line.rstrip('\n').split('\t')[:3]
        inv.append((ipaddress.ip_network(cidr, strict=False), label, zone))
inv.sort(key=lambda r: -r[0].prefixlen)
def who(ip):
    a = ipaddress.ip_address(ip)
    for net, label, zone in inv:
        if a in net:
            return label, zone
    return ('internet' if a.is_global else 'unmapped'), '-'
pairs, total, bad = collections.Counter(), 0, 0
for path in sys.argv[2:]:
    for line in open(path):
        f = line.split()
        if len(f) < 14 or f[0] == 'version' or f[13] != 'OK' or f[12] != 'ACCEPT':
            bad += f[0] != 'version'
            continue
        (s, sz), (d, dz) = who(f[3]), who(f[4])
        boundary = 'internet' if 'internet' in (s, d) else ('same-zone' if sz == dz else ('cross-zone' if '-' not in (sz, dz) else 'unmapped'))
        pairs[(s, d, boundary)] += int(f[9]); total += int(f[9])
for (s, d, b), n in pairs.most_common(20):
    print(f"{n:>15} B  {100 * n / max(total, 1):5.1f}%  {s} -> {d}  [{b}]")
print(f"total {total} B · rows skipped (REJECT, NODATA, malformed): {bad} · unmapped share: {100 * sum(n for (s, d, b), n in pairs.items() if 'unmapped' in (s, d)) / max(total, 1):.1f}%")
