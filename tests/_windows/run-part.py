"""One machine's share of every online check, on Windows: `run-part.py <part> <parts> <folder for the logs>`.

The checks are read from quality-gates.yml, so a new one runs here with no line added. The first six parts share the
guards' own suite, the longest; the rest are dealt out in turn.
"""
import os
import re
import subprocess
import sys
import time

import yaml

ELSEWHERE = {
    "apt-get": "installs a Linux package",
    "verify-fixture-counts": "reads the log the guards' suite leaves on the Linux machine",
    "lint-shell-portability": "its shellcheck is pinned to a Linux build, and another version reports other findings",
}
GUARDS = 6
part, parts, out = int(sys.argv[1]), int(sys.argv[2]), sys.argv[3]
os.makedirs(out, exist_ok=True)
with open(".github/workflows/quality-gates.yml", encoding="utf-8") as f:
    steps = yaml.safe_load(f)["jobs"]["part"]["steps"]
runs = [s["run"].strip() for s in steps if "run" in s and not any(word in s["run"] for word in ELSEWHERE)]
guards = [r for r in runs if "tests/hooks/run.sh" in r]
rest = [r for r in runs if r not in guards]
bash = os.path.join(os.environ.get("ProgramFiles", r"C:\Program Files"), "Git", "bin", "bash.exe")
red = []
for i, run in enumerate(guards if part < GUARDS else rest[part - GUARDS::parts - GUARDS]):
    name = os.path.join(out, "%d-%02d" % (part, i))
    with open(name + ".sh", "w", encoding="utf-8", newline="\n") as f:
        f.write('set -o pipefail\nexport HOOKS_SHARE=%d/%d\n' % (part, GUARDS) if part < GUARDS else 'set -o pipefail\n')
        f.write('export PATH="$PWD/templates/repo-baseline/.claude/scripts/windows:$PATH"\n' + run + "\n")
    began = time.time()
    with open(name + ".log", "wb") as log:
        try:
            code = subprocess.run([bash, name + ".sh"], stdout=log, stderr=subprocess.STDOUT,
                                  timeout=3600 if part < GUARDS else 2400).returncode
        except subprocess.TimeoutExpired:
            code = "out of time"
    print("%s  %ss  %s" % ("ok " if code == 0 else "RED", int(time.time() - began), run.split("\n")[0][:110]), flush=True)
    if code != 0:
        red.append(name + ".log")
for path in red:
    with open(path, encoding="utf-8", errors="replace") as f:
        lines = f.readlines()
        said = [line for line in lines[:-60] if re.search(r"FAIL|Error\b", line)][-40:]
        print("\n== %s\n%s" % (path, "".join(said + lines[-60:])))
sys.exit(bool(red))
