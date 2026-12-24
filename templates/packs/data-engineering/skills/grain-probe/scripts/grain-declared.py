import re, sys
GRAIN = re.compile(r'(?i)\bone\s+row\s+per\b|\bgrain\s*[:=]|\bat\s+the\s+grain\s+of\b|\bunique\s+per\b')
for path in open(sys.argv[1]).read().split('\n'):
    if not path:
        continue
    lines = open(path, encoding='utf-8', errors='replace').read().split('\n')
    name, start, ind = None, 0, -1
    def close(end):
        if name and not any(GRAIN.search(l) for l in lines[start:end]):
            print('%s:%d: %s: no grain sentence' % (path, start + 1, name))
    for i, l in enumerate(lines):
        m = re.match(r'^(\s*)-\s+name:\s*["\x27]?([\w.]+)', l)
        if m and (ind < 0 or len(m.group(1)) <= ind):
            close(i); name, start, ind = m.group(2), i, len(m.group(1))
        elif re.match(r'^\S', l) and not l.startswith('  '):
            close(i); name, ind = None, -1
    close(len(lines))
