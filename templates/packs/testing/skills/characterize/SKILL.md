---
name: characterize
description: Use before a refactor, an optimisation, an upgrade or a port, to pin what the code does today. Records the output of endpoints, commands and pure functions on sampled inputs, registers it as a baseline, and compares again after the change (gate G14). Run first in /add-feature P5, /refactor, /optimize, /upgrade-dep and /migrate.
kind: skill
pack: testing
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# characterize

Record what the code **does**, not what it should do, **before the first edit**; then any later change is compared with it. The format (inputs, `__golden__`, tolerance) is the one `parity-test-generate`
(migration pack) uses, and `.claude/scripts/behavior-diff.py` compares both.

## Stop when

- the files do not exist at the base commit: a new module has nothing to pin, so pin only what calls it;
- the tree already has edits to those files: use a clean tree, or `git worktree add --detach <dir> <base>`;
- a target changes by itself and cannot be frozen: write `not characterized: <why>`, never a golden file that differs each run.

**Never re-record to turn a difference green:** no `--update-snapshots`, no edit in `__golden__/`, no `--rebaseline`, unless the change was declared (step 6). `test-integrity.py` fails it.

## 1. What to pin

| Called by | When | Files |
|---|---|---|
| `/add-feature` P5 | after the plan or `design.md` is approved, before the first task | those it names, and what imports them |
| `/refactor`, `/optimize` | before the first edit | the scope |
| `/upgrade-dep` | on the tree before the upgrade | the modules that import the dependency |
| `/migrate`, `/port-feature` (when the migration pack is installed) | V1 is `parity-test-generate`'s; an in-place migration runs this first | the feature's entry points |

`bash .claude/scripts/baseline-capture.sh list` shows what is already registered: capture it, do not write it again. Callers come from the import graph:

```bash
grep -oE '`[A-Za-z0-9_./@-]+\.[A-Za-z0-9]+`' ai/runs/<run-id>/design.md | tr -d '`' | sort -u
python3 - .claude/_graph.json <file>... <<'PY'
import json, sys
g = json.load(open(sys.argv[1])); want = set(sys.argv[2:])
print("\n".join(sorted({e["from"] for e in g.get("edges", []) if e.get("to") in want})))
PY
```

No graph: search the call sites and say `callers: grep, not graph`. A target is an entry point those callers use: an exported function, a command, a route.

## 2. How to drive it

| Target | Drive | Record | Loosen in `tolerance.json` |
|---|---|---|---|
| Function | import it, call it once per input | the value, or `{"error": "<Type>"}` | float noise `numeric_tolerance`; sets `order_insensitive` |
| Command | the built program, arguments and stdin | exit code, stdout, first line of stderr | times and paths `ignore` or `structural` |
| Endpoint | the test server in process, a seeded database | status, body, the headers the contract names | ids and dates `structural`; trace headers `ignore` |

Freeze the clock, the seed, the locale, `TZ=UTC` and the data first. Use the project's real fakes: with a mocked collaborator you record the mock.

## 3. Inputs

`tests/characterization/<name>/inputs/NNN-<category>-<slug>.json`, each `{"category": "happy|error|edge|rule", "source": "<where it came from>", "input": …}`.
Take the arguments real callers pass (`path:line` in `source`); one input on each side of every branch and the boundary value itself; one per error it can give; a fixed-seed sample from the
project's factories. Never production data that was not anonymised, never an invented one to fill a count. Money, auth, tenant code or a large change: at least 30, or say why fewer.

## 4. Harness

`tests/characterization/<name>/run.<ext>` reads each input, drives the target and writes a file of the **same name** into `$REFRACT_BASELINE_OUT`. Beside it `tolerance.json`, with the five keys `exact`, `structural`,
`numeric_tolerance`, `order_insensitive`, `ignore` (paths like `$.ok.items[*].price`; JSON, not YAML).

```python
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.abspath(os.path.join(HERE, "..", "..", "..")))
from pricing.quote import quote
for name in sorted(os.listdir(os.path.join(HERE, "inputs"))):
    case = json.load(open(os.path.join(HERE, "inputs", name)))
    try: result = {"ok": quote(case["input"])}
    except Exception as e: result = {"error": type(e).__name__}
    json.dump(result, open(os.path.join(os.environ["REFRACT_BASELINE_OUT"], name), "w"), indent=2, sort_keys=True)
```

## 5. Register and capture

```bash
bash .claude/scripts/baseline-capture.sh register --id=<name> --kind=characterization \
  --engine=testing/characterize --command='<runtime> tests/characterization/<name>/run.<ext>' \
  --scope='<glob of the target files>' --artifact=tests/characterization/<name>/__golden__ \
  --harness=tests/characterization/<name>/run.<ext>,tests/characterization/<name>/inputs \
  --tolerance=tests/characterization/<name>/tolerance.json --compare=golden
bash .claude/scripts/baseline-capture.sh capture --run=<run-id>      # or --paths=<file>,<file>
```

It runs three times. Outputs that differ mark the entry `nondeterministic` with an owner and an end (`THR-WAIVER`), and it then guards nothing: fix the clock or the seed. Commit the harness, inputs, tolerance,
`__golden__/` and `.claude/baselines/main/manifest.json` together.

## 6. After the change

`python3 .claude/scripts/behavior-diff.py --gate=G14`. `SAME`: preserved. `DIFF`: a regression, so fix the code; or intended, and then the run's `acceptance.json` says so on that criterion:
`"changes_baseline": ["<name>/<case>"]`. When its own test is green, re-record in the same change: `baseline-capture.sh capture --out=main --rebaseline --entries=<name>`. A slowdown on purpose is declared the
same way (G4). A field nobody reads goes in `ignore` before the change, never after.

## Output

```
characterize: <name>   scope: <n> files (<k> callers via graph|grep)
  targets:   <entry point> (<surface>) …
  cases:     <N>: happy <a> · error <b> · edge <c> · rule <d>
  harness:   tests/characterization/<name>/run.<ext>  tolerance.json (<keys used>)
  baseline:  manifest entry `<name>` · captured ×3 @<sha> (deterministic | QUARANTINED until <date>)
  not characterized: <target>, <why>                        (one line each, never omitted)
```
