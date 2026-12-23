# Drops hits on tables created in the same file (or the same diff): stdin is `path:line:text`.
import os, re, sys
diff, files = os.environ.get("DIFF") == "1", sys.argv[1:]
CT = re.compile(r'(?i)\bcreate\s+table\s+(?:if\s+not\s+exists\s+)?([\w."`]+)|\bcreate_table\s+[:"\x27]([\w.]+)|'
                r'Schema::create\(\s*["\x27]([\w.]+)|\bcreateTable\(\s*["\x27`]([\w.]+)|\bop\.create_table\(\s*["\x27]([\w.]+)')
TB = re.compile(r'(?i)(?:\balter\s+table\s+(?:if\s+exists\s+)?(?:only\s+)?|\bon\s+(?!delete\b|update\b)(?:only\s+)?|\badd_index\s+:|'
                r'Schema::table\(\s*["\x27]|\balterTable\(\s*["\x27`])([\w."`]+)')
norm = lambda t: t.split(".")[-1].strip("\"`'").lower()
src, made = {}, {}
for f in files:
    try: src[f] = open(f, encoding="utf-8", errors="replace").read().split("\n")
    except OSError: continue
    made[f] = {norm(next(g for g in m.groups() if g)) for m in CT.finditer("\n".join(src[f]))}
every, dropped = set().union(*made.values()) if made else set(), 0
for hit in sys.stdin:
    f, n = (hit.split(":", 2) + ["", ""])[:2]
    k = int(n) if f in src and n.isdigit() else 0
    stmt = "\n".join(src[f][k - 1:k + 4]).split(";")[0] if k else ""          # this statement, forward
    tabs = TB.findall(stmt) or (TB.findall("\n".join(src[f][max(0, k - 4):k])) if k else [])
    if tabs and norm(tabs[0] if TB.search(stmt) else tabs[-1]) in (every if diff else made.get(f, set())):
        dropped += 1; continue
    sys.stdout.write(hit)
if dropped: sys.stderr.write(f"  ({dropped} hit(s) on tables created in the same {'diff' if diff else 'file'}: precedent 12)\n")
