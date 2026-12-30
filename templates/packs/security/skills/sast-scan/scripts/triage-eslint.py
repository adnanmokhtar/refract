"""Usage: python3 triage-eslint.py <scratch folder with eslint.json>. Counts hits per path class and rule; writes eslint-read-these.tsv: the production hits to read one by one."""
import json, os, re, sys, collections; S = sys.argv[1]; C = collections.Counter(); out = open(S + '/eslint-read-these.tsv', 'w')
PC = [('test', r'(^|/)(tests?|__tests__|__mocks__|e2e|fixtures|testdata)/|\.(test|spec|stories)\.\w+$'), ('tooling', r'(^|/)(scripts|tools|bin|\.claude|\.opencode|ai)/'), ('config', r'(^|/)[^/]*\.config\.\w+$')]
for f in json.load(open(S + '/eslint.json')):
    p = os.path.relpath(f['filePath']).replace(os.sep, "/"); cls = next((n for n, rx in PC if re.search(rx, p)), 'prod'); src = None
    for m in f['messages']:
        if not m.get('ruleId') or m['message'].startswith('Definition for rule'): continue
        kind = ''
        if cls == 'prod' and m['ruleId'] == 'security/detect-object-injection':
            src = src or open(f['filePath'], errors='replace').read().split('\n'); rest = src[m.get('endLine', m['line']) - 1][(m.get('endColumn') or m['column']) - 1:]
            kind = 'write' if re.match(r'\s*(=(?!=)|[-+*/?|&]{1,2}=|\+\+|--)', rest) else 'call' if re.match(r'\s*(\?\.)?\(', rest) else 'read'
        C[(cls, m['ruleId'], kind)] += 1
        if cls == 'prod' and kind != 'read': out.write(f"{p}:{m['line']}\t{m['ruleId']}\t{kind}\n")
for k, v in sorted(C.items()): print(v, *k)
