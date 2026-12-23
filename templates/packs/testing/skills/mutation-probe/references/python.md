# mutation-probe: Python

## Python

- **Tool:** mutmut 3.8.0
- **Diff-scoped run:** `[tool.mutmut] source_paths = ["src/pkg"]`, then `mutmut run "<mutant-name globs>"` (the command below)
- **Survivor in the report:** `mutmut results` → `survived`; `mutmut show <name>`
- **Trap:** **`--paths-to-mutate` is gone** (`Error: No such option`); mutates only inside functions; POSIX only; `mutate_only_covered_lines` also skips `# pragma: no cover` lines

## Python

- **Tool:** cosmic-ray 8.7.0
- **Diff-scoped run:** `cosmic-ray init cr.toml s.sqlite && cr-filter-git --config cr.toml s.sqlite && cosmic-ray exec cr.toml s.sqlite && cr-report s.sqlite`
- **Survivor in the report:** `cr-report`
- **Trap:** the git filter's branch defaults to `master`; set it in `cr.toml`

## Run it on the scope

`$W` is the folder the scope script printed, `$BASE` the merge base. Mutmut 3; changed lines → mutant-name globs: functions `mod.x_fn__mutmut_*`, methods `mod.xǁClassǁfn__mutmut_*`

```bash
mutmut run $(python3 -c '
import ast, sys, collections
want = collections.defaultdict(set)
for it in open(sys.argv[1]).read().split():
    p, n = it.rsplit(":", 1); want[p].add(int(n))
for p, lines in want.items():
    if not p.endswith(".py"): continue
    mod = p[:-3].split("src/", 1)[-1].replace("/", ".").removesuffix(".__init__")
    def walk(body, cls=None):
        for d in body:
            if isinstance(d, ast.ClassDef): walk(d.body, d.name)
            elif isinstance(d, (ast.FunctionDef, ast.AsyncFunctionDef)) and lines & set(range(d.lineno, d.end_lineno + 1)):
                print(f"{mod}.xǁ{cls}ǁ{d.name}__mutmut_*" if cls else f"{mod}.x_{d.name}__mutmut_*")
    walk(ast.parse(open(p).read()).body)' "$W/mutable") && mutmut results
```
