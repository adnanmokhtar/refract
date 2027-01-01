"""One machine's share of every online check, on Windows: `run-part.py <part> <parts> <folder for the logs>`.
`run-part.py changed <base> <folder>` runs, before a merge, the checks that name a script or a test the branch changed.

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
out = sys.argv[3]
changed = sys.argv[1] == "changed"
part, parts = (GUARDS, GUARDS + 1) if changed else (int(sys.argv[1]), int(sys.argv[2]))
os.makedirs(out, exist_ok=True)
with open(".github/workflows/quality-gates.yml", encoding="utf-8") as f:
    steps = yaml.safe_load(f)["jobs"]["part"]["steps"]
runs = [s["run"].strip() for s in steps if "run" in s and not any(word in s["run"] for word in ELSEWHERE)]
guards = [r for r in runs if "tests/hooks/run.sh" in r]
rest = [r for r in runs if r not in guards]
if changed:  # the guards' suite is the long one: it stays for after the merge
    files = subprocess.run(["git", "diff", "--name-only", sys.argv[2] + "...HEAD"], capture_output=True, text=True, check=True).stdout.split("\n")
    names = {m.group(1) for m in (re.match(r"(?:scripts|tests)/([\w-]+)[./]", f) for f in files) if m} - {"_windows", "hooks"}
    rest = [r for r in rest if any(re.search(r"(?:scripts|tests)/%s[./]" % re.escape(n), r) for n in names)]
    print("%d of the checks name what the branch changed" % len(rest), flush=True)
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
                                  timeout=1200 if part < GUARDS else 2400).returncode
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
