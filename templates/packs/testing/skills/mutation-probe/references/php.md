# mutation-probe: PHP

## PHP

- **Tool:** Infection 0.35.6
- **Diff-scoped run:** `infection --git-diff-lines --git-diff-base=<base> --min-covered-msi=100 --show-mutations=max --threads=max`
- **Survivor in the report:** escaped mutants
- **Trap:** the diff base defaults to `master`; uncovered code is not mutated unless `--with-uncovered`; timeouts count as killed unless `--with-timeouts`
