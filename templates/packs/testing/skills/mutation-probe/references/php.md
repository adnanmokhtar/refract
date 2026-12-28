# mutation-probe: PHP

- Infection 0.35.6: `infection --git-diff-lines --git-diff-base=<base> --min-covered-msi=100 --show-mutations=max --threads=max`; survivors are "escaped".
- The base defaults to `master`. Uncovered code is mutated only with `--with-uncovered`; timeouts count as killed unless `--with-timeouts`.
