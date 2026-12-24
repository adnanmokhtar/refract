# suite-execution-scan: Python

## pytest 9

- **Collected-list oracle:** `pytest --collect-only -q`; `-W error::pytest.PytestCollectionWarning`
- **Focus / skip guard:** `-o xfail_strict=true`
- **Masking switches to look for:** `-p no:warnings`, `PYTHONOPTIMIZE`
- **Retry and its flaky gate:** `--reruns`, `@pytest.mark.flaky`; no flaky gate
