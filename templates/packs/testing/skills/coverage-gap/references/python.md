# coverage-gap: Python

## pytest

- **Producer: every source file, branches on:** `pytest --cov=<pkg or src dir> --cov-branch --cov-report=xml --cov-report=lcov`
- **Report:** `coverage.xml`
- **Trap:** bare `--cov` (no source) measures only imported modules
