# mutation-probe: Python

- **mutmut 3.8.0.** `[tool.mutmut] source_paths = ["src/pkg"]`, then the command below; `mutmut show <name>` prints one. **`--paths-to-mutate` is gone.** It mutates only inside functions, on POSIX only; `mutate_only_covered_lines` also skips `# pragma: no cover` lines.
- **cosmic-ray 8.7.0.** `cosmic-ray init cr.toml s.sqlite && cr-filter-git --config cr.toml s.sqlite && cosmic-ray exec cr.toml s.sqlite && cr-report s.sqlite`. The git filter's branch defaults to `master`: set it in `cr.toml`.

Mutmut on the scope; changed lines become mutant names, functions `mod.x_fn__mutmut_*`, methods `mod.xǁClassǁfn__mutmut_*`:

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
