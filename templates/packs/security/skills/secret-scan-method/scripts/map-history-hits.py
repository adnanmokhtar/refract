"""Usage: python3 -I map-history-hits.py history.patch leaks-history.json unreachable-commits.txt. Turns gitleaks stdin hits back into commit, path, added or removed, rule."""
import json, sys
hits = json.load(open(sys.argv[2])); lost = set(open(sys.argv[3]).read().split()); want = {}
for i, h in enumerate(hits): want.setdefault(h["StartLine"], []).append(i)
commit = path = None; at = {}
for n, line in enumerate(open(sys.argv[1], encoding="utf-8", errors="replace"), 1):
    if line.startswith("commit ") and len(line.split()) == 2: commit = line.split()[1]
    elif line.startswith("diff --git "): path = line.rstrip("\n").split(" b/", 1)[-1]
    for i in want.get(n, ()): at[i] = (commit, path, {"+": "added", "-": "removed"}.get(line[:1], "context"))
for i, h in enumerate(hits):
    c, p, how = at.get(i, ("?", "?", "?"))
    print(f"{c[:12]} {p} {how} {h['RuleID']} entropy={h.get('Entropy', 0):.2f}" + (" UNREACHABLE" if c in lost else ""))
