"""Pins scripts/other-readers.py:
1. The screen's own copy of a server list comes first, though one writes snake_case and the other camelCase.
2. A file the change touches, a test, an installed package and a file with nothing in common are not named.
3. Each named file has the lines to open. A name found everywhere counts for nothing.
4. `-` reads the change from stdin; a change of text only prints nothing, exit 0.
5. The project copy and the global copy are byte-identical."""
import pathlib, subprocess, sys, tempfile
ROOT = pathlib.Path(__file__).resolve().parents[2]
TOOL = ROOT / 'scripts/other-readers.py'
passed, failed = 0, []
def ok(name, holds):
    global passed
    if holds: passed += 1
    else: failed.append(name)
SCREEN = 'import { x } from "y";\nconst blocked = {\n  suppliedToMerchant: true,\n  suppliedToMarketer: true,\n};\n'
FILES = {
    'api/guards.ts': 'export const settledMarks = [\n  "supplied_to_merchant",\n  "supplied_to_marketer",\n  "supplied_from_shipping",\n];\nconst commonName = 1;\n',
    'web/reader-filters.ts': SCREEN, 'web/reader-filters.spec.ts': SCREEN, 'node_modules/x/index.ts': SCREEN,
    'web/label.ts': 'const once = suppliedToMerchant;\n',
    **{f'api/plain{i}.ts': f'export const commonName = {i}; const otherThing{i} = commonName;\n' for i in range(30)},
}
CHANGE = '--- a/api/guards.ts\n+++ b/api/guards.ts\n@@ -1,6 +1,7 @@\n export const settledMarks = [\n   "supplied_to_merchant",\n   "supplied_to_marketer",\n+  "supplied_from_shipping",\n ];\n const commonName = 1;\n'
with tempfile.TemporaryDirectory() as d:
    root = pathlib.Path(d)
    for name, text in {**FILES, 'change.diff': CHANGE, 'text.diff': '--- a/README.md\n+++ b/README.md\n@@ -1 +1 @@\n+supplied_to_merchant supplied_to_marketer\n'}.items():
        (root / name).parent.mkdir(parents=True, exist_ok=True); (root / name).write_text(text)
    def run(*args, stdin=None):
        r = subprocess.run([sys.executable, str(TOOL), *args, f'--root={root}'], input=stdin, capture_output=True, text=True)
        return r.returncode, r.stdout.splitlines()
    rc, out = run(str(root / 'change.diff'))
    ok('exit 0', rc == 0)
    ok('the copy of the list is first', out and out[0].startswith('web/reader-filters.ts '))
    ok('its lines are named', out and 'suppliedToMerchant:3' in out[0] and 'suppliedToMarketer:4' in out[0])
    ok('a lesser one after it, and nothing else', len(out) == 2 and out[1].startswith('web/label.ts '))
    ok('stdin reads the same', run('-', stdin=CHANGE) == (0, out))
    ok('--top', len(run(str(root / 'change.diff'), '--top=1')[1]) == 1)
    ok('a change of text only', run(str(root / 'text.diff')) == (0, []))
ok('the two copies are one', TOOL.read_bytes() == (ROOT / 'templates/repo-baseline/.claude/scripts/other-readers.py').read_bytes())
print(f'other-readers: {passed} passed, {len(failed)} failed', *failed, sep='\n  ' if failed else '')
sys.exit(bool(failed))
