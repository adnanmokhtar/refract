"""Usage: python3 -I read-pnpm-lock.py pnpm-lock.yaml [package-name regex]. Offline: resolved versions, who asks for them directly, and URL or tarball packages."""
import re, sys, collections
pat = re.compile(sys.argv[2] if len(sys.argv) > 2 else '.')
sec = imp = dep = None; ver = collections.defaultdict(set); direct = collections.defaultdict(set); url = []
for line in open(sys.argv[1], encoding='utf-8'):
    line = line.rstrip('\n')
    if re.match(r'\S', line): sec = line.rstrip(':'); continue
    if sec == 'importers':
        m = re.match(r"^  (\S.*):$", line)
        if m: imp = m.group(1).strip("'"); continue
        m = re.match(r"^      '?([^':]+)'?:$", line)
        if m: dep = m.group(1); continue
        m = re.match(r"^        version: '?([^'(\s]+)", line)
        if m and dep and pat.search(dep): direct[dep].add(imp + ' -> ' + m.group(1))
    elif sec == 'packages':
        if re.match(r"^  \S.*:$", line):
            k = line.strip()[:-1].strip("'").split('(')[0]; i = k.find('@', 1)
            if i > 0 and pat.search(k[:i]): ver[k[:i]].add(k[i + 1:])
        if re.match(r'^\s+resolution: \{[^}]*tarball:', line): url.append(line.strip())
for n in sorted(ver): print(f"{n}: {', '.join(sorted(ver[n]))}" + ("   direct in " + '; '.join(sorted(direct[n])) if n in direct else ''))
for u in url: print('URL/TARBALL', u)
