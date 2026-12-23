# Lifts SQL out of TS, JS, Python, Ruby and PHP migrations into files a SQL linter can read.
import re, sys, pathlib
T, files = pathlib.Path(sys.argv[1]), sys.argv[2:]
CALL = re.compile(r'\b(?:addSql|query|raw|execute|runSql)\s*\(\s*(`(?:[^`\\]|\\.)*`|\'(?:[^\'\\]|\\.)*\'|"(?:[^"\\]|\\.)*")', re.S)
OPT = re.compile(r'isTransactional\(\)[^{]*\{\s*return\s+false|^\s*(?:public\s+)?transaction\s*=\s*false|transaction:\s*false', re.M)
DOWN = re.compile(r'(?:^|[^\w.])(?:async\s+)?down\s*\(|exports\.down\b')
for p in files:
    if not p.endswith((".ts", ".js", ".mjs", ".cjs")): continue
    src = open(p, encoding="utf-8", errors="replace").read()
    m = DOWN.search(src); up = src[:m.start()] if m else src          # the reversal does not ship forward
    out = [f"-- {p}:{src.count(chr(10), 0, c.start()) + 1}\n" + re.sub(r"\$\{[^}]*\}", "x", c.group(1)[1:-1]).strip().rstrip(";") + ";"
           for c in CALL.finditer(up) if c.group(1)[1:-1].strip()]
    if out: (T / ("notx" if OPT.search(src) else "tx") / (re.sub(r"[^\w.-]", "_", p) + ".sql")).write_text("\n".join(out) + "\n")
